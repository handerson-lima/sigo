import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import sharp from 'sharp';
import {id, decimalUnits, SCALE, hash, moduleName, active, manager, validateModules, hasModuleAccess} from './contracts';
import {
  mapPublicConstrutoras,
  isInvestidorAdminAuthority,
  validateAdminCreateInvestidorInput,
} from './investidor_contracts';
admin.initializeApp();
const db = admin.firestore();
const stamp = () => admin.firestore.FieldValue.serverTimestamp();
const fail = (code: functions.https.FunctionsErrorCode, message: string): never => { throw new functions.https.HttpsError(code, message); };
type Tx = admin.firestore.Transaction;
async function authority(tx: Tx, uid: string, c?: string, o?: string) {
  const userActive = (await tx.get(db.doc(`users/${uid}`))).data()?.isActive !== false;
  const dev = userActive && (await tx.get(db.doc(`dev_roles/${uid}`))).data()?.isActive === true;
  const cm = userActive && c ? (await tx.get(db.doc(`construtoras/${c}/construtora_members/${uid}`))).data() : undefined;
  const om = userActive && c && o ? (await tx.get(db.doc(`construtoras/${c}/obras/${o}/members/${uid}`))).data() : undefined;
  return {dev, cm, om, admin: dev || manager(cm), obraAdmin: dev || manager(cm) || (active(cm) && manager(om)),
    can: (module: string) => hasModuleAccess({dev, cm, om}, module, Boolean(o))};
}
function isAuthUserNotFound(e: any): boolean {
  return (
    e?.code === 'auth/user-not-found' ||
    e?.errorInfo?.code === 'auth/user-not-found' ||
    (typeof e?.message === 'string' && (e.message.includes('no user record') || e.message.includes('user-not-found')))
  );
}
async function requireDevPrecheck(uid: string) {
  const [userSnap, devSnap] = await Promise.all([
    db.doc(`users/${uid}`).get(),
    db.doc(`dev_roles/${uid}`).get(),
  ]);
  if (userSnap.data()?.isActive === false || devSnap.data()?.isActive !== true) {
    fail('permission-denied', 'Dev confiável obrigatório');
  }
}
function callable(action: string, handler: (data: any, uid: string) => Promise<any>) {
  return functions.https.onCall(async (data, context) => {
    if (!context.auth) return fail('unauthenticated', 'Entre novamente.');
    try {
      if (data?.actorUid && data.actorUid !== context.auth.uid) return fail('unauthenticated', 'A conta mudou. Entre com o usuário que criou a operação.');
      return await handler(data || {}, context.auth.uid);
    }
    catch (error: any) {
      try { await db.collection('audit').add({action, actor: context.auth.uid, target: typeof data?.construtoraId === 'string' ? data.construtoraId : null, result: 'rejected', code: String(error.code || 'invalid-argument'), at: stamp()}); } catch (_) { /* Falha transitória não deve mascarar o resultado original. */ }
      if (error instanceof functions.https.HttpsError) throw error;
      if ([4, 14, 500, 503, 'ENOTFOUND', 'ETIMEDOUT', 'ECONNRESET'].includes(error.code)) return fail('unavailable', 'Serviço temporariamente indisponível. Tente novamente.');
      if (error.code === 404) return fail('failed-precondition', 'Anexo obrigatório não encontrado.');
      return fail('invalid-argument', error.message || 'Entrada inválida');
    }
  });
}
function audit(tx: Tx, actor: string, action: string, target: string, extra: any = {}) {
  tx.create(db.collection('audit').doc(), {actor, action, target, result: 'accepted', at: stamp(), ...extra});
}
export const setDevRole = callable('setDevRole', async (d, uid) => {
  const target = id(d.userId); if (typeof d.isActive !== 'boolean') throw new Error('isActive obrigatório');
  if (target === uid && !d.isActive) fail('failed-precondition', 'Outro dev deve revogar seu acesso.');
  await requireDevPrecheck(uid);
  try {
    await admin.auth().getUser(target);
  } catch (e: any) {
    if (isAuthUserNotFound(e)) fail('not-found', 'Usuário não encontrado');
    throw e;
  }
  return db.runTransaction(async tx => {
    if (!(await authority(tx, uid)).dev) fail('permission-denied', 'Dev confiável obrigatório');
    tx.set(db.doc(`dev_roles/${target}`), {isActive: d.isActive, updatedBy: uid, updatedAt: stamp()});
    tx.update(db.doc(`users/${target}`), {globalRole: d.isActive ? 'dev' : 'user', updatedAt: stamp()});
    audit(tx, uid, 'setDevRole', target, {isActive: d.isActive}); return {ok: true};
  });
});
export const adminDeleteUser = callable('adminDeleteUser', async (d, uid) => {
  const target = id(d.userId);
  if (target === uid) fail('failed-precondition', 'Você não pode excluir sua própria conta.');
  await requireDevPrecheck(uid);
  let authExists = true;
  try {
    await admin.auth().getUser(target);
  } catch (e: any) {
    if (isAuthUserNotFound(e)) authExists = false;
    else throw e;
  }
  const userRef = db.doc(`users/${target}`);
  const userSnap = await userRef.get();
  if (!authExists && !userSnap.exists) fail('not-found', 'Usuário não encontrado');

  const [notificationsSnap, cmSnap, omSnap, provSnap] = await Promise.all([
    db.collection(`users/${target}/notifications`).get(),
    db.collectionGroup('construtora_members').where('userId', '==', target).get(),
    db.collectionGroup('members').where('userId', '==', target).get(),
    db.collection('user_provisioning').where('target', '==', target).get(),
  ]);

  const coreRefs = [userRef, db.doc(`dev_roles/${target}`)];
  const secondaryUnique = new Map<string, admin.firestore.DocumentReference>();
  for (const ref of [
    ...notificationsSnap.docs.map(doc => doc.ref),
    ...cmSnap.docs.map(doc => doc.ref),
    ...omSnap.docs.map(doc => doc.ref),
    ...provSnap.docs.map(doc => doc.ref),
  ]) {
    if (ref.path !== coreRefs[0].path && ref.path !== coreRefs[1].path) {
      secondaryUnique.set(ref.path, ref);
    }
  }
  const secondaryRefs = [...secondaryUnique.values()];
  const txBatchLimit = 450;
  const secondaryCapacity = txBatchLimit - coreRefs.length;
  const txRefs = [...coreRefs, ...secondaryRefs.slice(0, secondaryCapacity)];
  const remainingRefs = secondaryRefs.slice(secondaryCapacity);

  if (remainingRefs.length > 0) {
    await db.runTransaction(async tx => {
      if (!(await authority(tx, uid)).dev) fail('permission-denied', 'Dev confiável obrigatório');
    });
    for (let i = 0; i < remainingRefs.length; i += txBatchLimit) {
      const batch = db.batch();
      for (const ref of remainingRefs.slice(i, i + txBatchLimit)) batch.delete(ref);
      await batch.commit();
    }
  }

  await db.runTransaction(async tx => {
    if (!(await authority(tx, uid)).dev) fail('permission-denied', 'Dev confiável obrigatório');
    for (const ref of txRefs) tx.delete(ref);
    audit(tx, uid, 'adminDeleteUser', target, {
      deletedAuth: authExists,
      deletedMemberships: cmSnap.size + omSnap.size,
      deletedNotifications: notificationsSnap.size,
      deletedProvisioning: provSnap.size,
    });
  });

  if (authExists) {
    try {
      await admin.auth().deleteUser(target);
    } catch (e: any) {
      if (!isAuthUserNotFound(e)) throw e;
    }
  }

  return {ok: true};
});
export const adminSetUserActive = callable('adminSetUserActive', async (d, uid) => {
  const target = id(d.userId);
  if (typeof d.isActive !== 'boolean') throw new Error('isActive obrigatório');
  if (target === uid && !d.isActive) fail('failed-precondition', 'Outro dev deve desativar sua conta.');
  await requireDevPrecheck(uid);
  const userRef = db.doc(`users/${target}`);
  const userSnap = await userRef.get();
  let authUser: admin.auth.UserRecord | undefined;
  try {
    authUser = await admin.auth().getUser(target);
  } catch (e: any) {
    if (!isAuthUserNotFound(e)) throw e;
  }
  if (!authUser && !userSnap.exists) fail('not-found', 'Usuário não encontrado');
  await db.runTransaction(async tx => {
    if (!(await authority(tx, uid)).dev) fail('permission-denied', 'Dev confiável obrigatório');
    const fresh = await tx.get(userRef);
    if (!fresh.exists) {
      tx.set(userRef, {
        id: target,
        email: authUser?.email || '',
        displayName: authUser?.displayName || authUser?.email || target,
        globalRole: 'user',
        isActive: d.isActive,
        createdAt: stamp(),
        updatedAt: stamp(),
      });
    } else {
      tx.update(userRef, {isActive: d.isActive, updatedAt: stamp()});
    }
    audit(tx, uid, 'adminSetUserActive', target, {isActive: d.isActive});
  });
  if (authUser) {
    await admin.auth().updateUser(target, {disabled: !d.isActive});
    if (!d.isActive) await admin.auth().revokeRefreshTokens(target);
  }
  return {ok: true, isActive: d.isActive};
});
export const adminResetUserPassword = callable('adminResetUserPassword', async (d, uid) => {
  const target = id(d.userId);
  if (typeof d.password !== 'string' || d.password.length < 8) throw new Error('Senha deve ter no mínimo 8 caracteres');
  await requireDevPrecheck(uid);
  try {
    await admin.auth().getUser(target);
  } catch (e: any) {
    if (isAuthUserNotFound(e)) fail('not-found', 'Usuário não encontrado');
    throw e;
  }
  await db.runTransaction(async tx => {
    if (!(await authority(tx, uid)).dev) fail('permission-denied', 'Dev confiável obrigatório');
    audit(tx, uid, 'adminResetUserPassword', target);
  });
  try {
    await admin.auth().updateUser(target, {password: d.password});
  } catch (e: any) {
    if (isAuthUserNotFound(e)) fail('not-found', 'Usuário não encontrado');
    throw e;
  }
  return {ok: true};
});
async function membership(d: any, uid: string) {
  const c = id(d.construtoraId), o = d.obraId ? id(d.obraId) : undefined;
  const role = d.role || 'member';
  const validRoles = o ? ['admin', 'member', 'operario'] : ['admin', 'member', 'operario', 'owner'];
  if (!validRoles.includes(role)) throw new Error('Papel inválido');
  const hasExplicitModules = d.modules !== undefined;
  const modules = hasExplicitModules
    ? validateModules(d.modules, o ? 'obra' : 'construtora')
    : undefined;

  // Resolve target UID, intercepting user-not-found to create an access_request
  let target: string;
  try {
    target = d.userId ? id(d.userId) : (await admin.auth().getUserByEmail(d.email)).uid;
  } catch (e: any) {
    if (isAuthUserNotFound(e) && !d.userId && !o) {
      // Admin requesting a new user: create access_request and return gracefully
      const displayName = typeof d.displayName === 'string' && d.displayName.trim() ? d.displayName.trim() : d.email;
      await db.runTransaction(async tx => {
        const a = await authority(tx, uid, c, o);
        if (!(a.admin)) fail('permission-denied', 'Sem permissão para gerir vínculo');
        const parent = db.doc(`construtoras/${c}`);
        if (!(await tx.get(parent)).exists) fail('not-found', 'Construtora ausente');
      });
      await db.collection('access_requests').add({
        email: d.email,
        displayName,
        role,
        construtoraId: c,
        requestedBy: uid,
        status: 'pending',
        createdAt: stamp(),
      });
      return {ok: true, pendingCreation: true};
    }
    throw e;
  }

  return db.runTransaction(async tx => {
    const a = await authority(tx, uid, c, o);
    if (!(o ? a.obraAdmin : a.admin)) fail('permission-denied', 'Sem permissão para gerir vínculo');
    const parent = db.doc(o ? `construtoras/${c}/obras/${o}` : `construtoras/${c}`);
    const parentSnap = await tx.get(parent);
    let mirrorLoteamentoData: admin.firestore.DocumentData | undefined;
    if (!parentSnap.exists) {
      if (!o) fail('not-found', 'Escopo ausente');
      let loteamentoSnap = await tx.get(db.doc(`loteamentos/${o}`));
      let loteamentoData = loteamentoSnap.data();
      if (!loteamentoSnap.exists || loteamentoData?.construtoraId !== c) {
        const legacyQuery = await tx.get(
          db.collection('loteamentos')
            .where('construtoraId', '==', c)
            .where('obraId', '==', o)
            .limit(1)
        );
        if (legacyQuery.empty) {
          fail('not-found', 'Escopo ausente');
        }
        loteamentoSnap = legacyQuery.docs[0];
        loteamentoData = loteamentoSnap.data();
      }
      mirrorLoteamentoData = loteamentoData;
    }
    const profile = (await tx.get(db.doc(`users/${target}`))).data();
    if (!profile) fail('not-found', 'Perfil ausente');
    const ref = parent.collection(o ? 'members' : 'construtora_members').doc(target);
    const existing = (await tx.get(ref)).data();
    const isOwnerRequested = !o && (role === 'owner' || d.isOwner === true);
    if ((isOwnerRequested || existing?.isOwner) && !a.dev) fail('permission-denied', 'Apenas dev altera proprietário');
    if (o && !(await tx.get(db.doc(`construtoras/${c}/construtora_members/${target}`))).data()?.isActive) fail('failed-precondition', 'Vínculo ativo na construtora obrigatório');
    const willBeOwner = a.dev ? (isOwnerRequested || (d.isOwner !== false && existing?.isOwner === true && role === 'owner')) : false;
    const finalRole = willBeOwner ? 'owner' : role;
    const finalIsAdmin = finalRole === 'admin' || willBeOwner;
    if (o && mirrorLoteamentoData) {
      tx.set(parent, {
        id: o,
        construtoraId: c,
        name: mirrorLoteamentoData.name || o,
        createdAt: mirrorLoteamentoData.createdAt || stamp(),
        isActive: true,
      }, {merge: true});
    }
    const preservedModules = Array.isArray(existing?.modules)
      ? existing!.modules.filter((m: unknown): m is string => typeof m === 'string').map(moduleName)
      : [];
    const finalModules = [...new Set(modules !== undefined ? modules : preservedModules)];
    tx.set(ref, {userId: target, construtoraId: c, ...(o ? {obraId: o} : {}), email: profile!.email, displayName: profile!.displayName,
      role: finalRole, modules: finalModules, isAdmin: finalIsAdmin, isOwner: willBeOwner,
      isActive: d.isActive !== false, joinedAt: existing?.joinedAt || stamp(), updatedAt: stamp()});
    audit(tx, uid, 'setMembership', ref.path, {role: finalRole, isOwner: willBeOwner, modules: finalModules}); return {ok: true, uid: target};
  });
}
export const setMembership = callable('setMembership', membership);
export const setConstrutoraRole = callable('setConstrutoraRole', membership);

export const setMemberPermissions = callable('setMemberPermissions', async (d, uid) => {
  const c = id(d.construtoraId, 'construtoraId');
  const target = id(d.userId, 'userId');
  const hasOrgModules = d.construtoraModules !== undefined;
  const orgModules = hasOrgModules
    ? validateModules(d.construtoraModules, 'construtora')
    : undefined;

  const hasObraPerms = d.obraPermissions !== undefined;
  type ObraPermInput = {obraId: string; role?: string; modules: string[]; isActive?: boolean};
  const obraEntries: ObraPermInput[] = [];
  if (hasObraPerms) {
    if (!d.obraPermissions || typeof d.obraPermissions !== 'object' || Array.isArray(d.obraPermissions)) {
      throw new Error('obraPermissions inválido');
    }
    const entries = Object.entries(d.obraPermissions);
    if (entries.length > 50) {
      throw new Error('Limite máximo de 50 loteamentos por atualização');
    }
    for (const [rawObraId, rawCfg] of entries) {
      const obraId = id(rawObraId, 'obraId');
      if (!rawCfg || typeof rawCfg !== 'object' || Array.isArray(rawCfg)) {
        throw new Error('Configuração de obra inválida');
      }
      const cfg = rawCfg as Record<string, any>;
      if (cfg.role !== undefined && !['operario', 'member', 'admin'].includes(cfg.role)) {
        throw new Error('Papel inválido para obra');
      }
      if (cfg.isActive !== undefined && typeof cfg.isActive !== 'boolean') {
        throw new Error('isActive inválido para obra');
      }
      const modules = validateModules(cfg.modules ?? [], 'obra');
      obraEntries.push({
        obraId,
        role: cfg.role,
        modules,
        isActive: cfg.isActive,
      });
    }
  }

  if (!hasOrgModules && obraEntries.length === 0) {
    throw new Error('Nenhuma permissão informada');
  }

  return db.runTransaction(async tx => {
    const a = await authority(tx, uid, c);
    if (!a.admin) fail('permission-denied', 'Sem permissão para gerir permissões');

    const construtoraSnap = await tx.get(db.doc(`construtoras/${c}`));
    if (!construtoraSnap.exists || construtoraSnap.data()?.isActive === false) {
      fail('not-found', 'Construtora ausente ou inativa');
    }

    const cmRef = db.doc(`construtoras/${c}/construtora_members/${target}`);
    const cmSnap = await tx.get(cmRef);
    const existingCm = cmSnap.data();
    if (!cmSnap.exists || existingCm?.isActive !== true) {
      fail('failed-precondition', 'Membro inativo ou ausente na construtora');
    }
    if (existingCm?.isOwner && !a.dev) {
      fail('permission-denied', 'Apenas dev altera proprietário');
    }

    const profileSnap = await tx.get(db.doc(`users/${target}`));
    const profile = profileSnap.data();

    // Todas as leituras de obras/loteamentos/members antes de qualquer escrita na transaction.
    const obraContexts: Array<{
      input: ObraPermInput;
      obraRef: admin.firestore.DocumentReference;
      obraExists: boolean;
      mirrorLoteamento?: admin.firestore.DocumentData;
      omRef: admin.firestore.DocumentReference;
      existingOm?: admin.firestore.DocumentData;
    }> = [];

    for (const entry of obraEntries) {
      const obraRef = db.doc(`construtoras/${c}/obras/${entry.obraId}`);
      const obraSnap = await tx.get(obraRef);
      let mirrorLoteamento: admin.firestore.DocumentData | undefined;
      if (!obraSnap.exists) {
        let lotSnap = await tx.get(db.doc(`loteamentos/${entry.obraId}`));
        let lotData = lotSnap.data();
        if (!lotSnap.exists || lotData?.construtoraId !== c) {
          const legacyQuery = await tx.get(
            db.collection('loteamentos')
              .where('construtoraId', '==', c)
              .where('obraId', '==', entry.obraId)
              .limit(1)
          );
          if (legacyQuery.empty) {
            fail('not-found', `Loteamento ${entry.obraId} não encontrado`);
          }
          lotSnap = legacyQuery.docs[0];
          lotData = lotSnap.data();
        }
        mirrorLoteamento = lotData;
      } else if (obraSnap.data()?.isActive === false) {
        fail('failed-precondition', `Loteamento ${entry.obraId} inativo`);
      }

      const omRef = obraRef.collection('members').doc(target);
      const omSnap = await tx.get(omRef);
      obraContexts.push({
        input: entry,
        obraRef,
        obraExists: obraSnap.exists,
        mirrorLoteamento,
        omRef,
        existingOm: omSnap.data(),
      });
    }

    const auditAfter: Record<string, any> = {};
    const auditBefore: Record<string, any> = {};

    if (hasOrgModules) {
      auditBefore.construtoraModules = Array.isArray(existingCm?.modules) ? existingCm!.modules : [];
      auditAfter.construtoraModules = orgModules;
      tx.set(cmRef, {
        modules: orgModules,
        updatedAt: stamp(),
      }, {merge: true});
    }

    if (obraContexts.length > 0) {
      auditBefore.obraPermissions = {};
      auditAfter.obraPermissions = {};
    }

    for (const ctx of obraContexts) {
      const {input, obraRef, obraExists, mirrorLoteamento, omRef, existingOm} = ctx;
      if (!obraExists && mirrorLoteamento) {
        tx.set(obraRef, {
          id: input.obraId,
          construtoraId: c,
          name: mirrorLoteamento.name || input.obraId,
          createdAt: mirrorLoteamento.createdAt || stamp(),
          isActive: true,
        }, {merge: true});
      }

      const resolvedRole = input.role ?? (
        existingOm?.role || (existingOm?.isAdmin === true ? 'admin' : 'operario')
      );
      const isAdminRole = resolvedRole === 'admin';
      const resolvedActive = input.isActive !== undefined
        ? input.isActive
        : (existingOm ? existingOm.isActive !== false : true);

      auditBefore.obraPermissions[input.obraId] = {
        role: existingOm?.role ?? null,
        modules: Array.isArray(existingOm?.modules) ? existingOm!.modules : [],
        isActive: existingOm?.isActive ?? null,
      };
      auditAfter.obraPermissions[input.obraId] = {
        role: resolvedRole,
        modules: input.modules,
        isActive: resolvedActive,
      };

      tx.set(omRef, {
        userId: target,
        construtoraId: c,
        obraId: input.obraId,
        email: existingOm?.email || existingCm?.email || profile?.email || '',
        displayName: existingOm?.displayName || existingCm?.displayName || profile?.displayName || '',
        role: resolvedRole,
        modules: input.modules,
        isAdmin: isAdminRole,
        isOwner: false,
        isActive: resolvedActive,
        joinedAt: existingOm?.joinedAt || stamp(),
        updatedAt: stamp(),
      });
    }

    audit(tx, uid, 'setMemberPermissions', cmRef.path, {
      before: auditBefore,
      after: auditAfter,
    });
    return {ok: true, userId: target};
  });
});
export const approveAccessRequest = callable('approveAccessRequest', async (d, uid) => {
  const requestId = id(d.requestId);
  if (typeof d.password !== 'string' || d.password.length < 8) throw new Error('Senha deve ter no mínimo 8 caracteres');
  const requestRef = db.doc(`access_requests/${requestId}`);
  const requestSnap = await requestRef.get();
  if (!requestSnap.exists) fail('not-found', 'Solicitação não encontrada');
  const req = requestSnap.data()!;
  // Idempotency: already approved
  if (req.status === 'approved') return {ok: true};
  if (req.status !== 'pending') fail('failed-precondition', 'Solicitação não está pendente');
  // Validate dev role outside transaction for Auth operations
  await requireDevPrecheck(uid);
  // Deterministic UID to allow retry idempotency
  const target = hash({requestId}).slice(0, 28);
  try {
    await admin.auth().createUser({uid: target, email: req.email, password: d.password, displayName: req.displayName});
  } catch (e: any) {
    if (e.code !== 'auth/uid-already-exists') throw e;
  }
  const sevenDays = 7 * 24 * 60 * 60 * 1000;
  const expiresAt = admin.firestore.Timestamp.fromMillis(Date.now() + sevenDays);
  await db.runTransaction(async tx => {
    if (!(await authority(tx, uid)).dev) fail('permission-denied', 'Dev revogado');
    // Re-check idempotency inside transaction
    const fresh = (await tx.get(requestRef)).data();
    if (fresh?.status === 'approved') return;
    // Create user profile
    tx.set(db.doc(`users/${target}`), {id: target, email: req.email, displayName: req.displayName, globalRole: 'user', isActive: true, createdAt: stamp(), updatedAt: stamp()});
    // Grant membership on the construtora
    const c = id(req.construtoraId);
    const role = req.role || 'member';
    const finalIsAdmin = role === 'admin';
    const memberRef = db.doc(`construtoras/${c}/construtora_members/${target}`);
    tx.set(memberRef, {userId: target, construtoraId: c, email: req.email, displayName: req.displayName,
      role, modules: [], isAdmin: finalIsAdmin, isOwner: false, isActive: true, joinedAt: stamp(), updatedAt: stamp()});
    // Mark request approved
    tx.update(requestRef, {status: 'approved', approvedBy: uid, approvedAt: stamp()});
    // Notify the requesting admin (ephemeral notification)
    const notifRef = db.collection(`users/${req.requestedBy}/notifications`).doc();
    const roleLabel = role === 'admin' ? 'Administrador' : role === 'owner' ? 'Proprietário' : 'Operário';
    tx.create(notifRef, {
      title: `Conta criada: ${req.displayName}`,
      body: `A conta de ${req.displayName} (${req.email}) foi criada como ${roleLabel}. Senha provisória: ${d.password}. Compartilhe com o funcionário e oriente-o a alterar no primeiro acesso.`,
      read: false,
      createdAt: stamp(),
      expiresAt,
    });
    audit(tx, uid, 'approveAccessRequest', requestRef.path, {target, construtoraId: c, role});
  });
  return {ok: true, uid: target};
});
export const adminCreateUser = callable('adminCreateUser', async (d, uid) => {
  const op = id(d.operationId); const ref = db.doc(`user_provisioning/${hash([uid, op])}`);
  if (typeof d.email !== 'string' || typeof d.password !== 'string' || d.password.length < 8 || typeof d.displayName !== 'string' || !['user', 'dev'].includes(d.globalRole || 'user')) throw new Error('Dados inválidos');
  const payloadHash = hash({email: d.email, displayName: d.displayName, role: d.globalRole || 'user'});
  // Stable UID allows retry after Auth succeeds and Firestore fails. Password is never persisted.
  const target = hash({uid, op}).slice(0, 28);
  await db.runTransaction(async tx => {
    if (!(await authority(tx, uid)).dev) fail('permission-denied', 'Dev confiável obrigatório');
    const old = (await tx.get(ref)).data();
    if (old && old.payloadHash !== payloadHash) fail('already-exists', 'Operação divergente');
    if (!old) tx.create(ref, {payloadHash, target, status: 'pending', at: stamp()});
  });
  try { await admin.auth().createUser({uid: target, email: d.email, password: d.password, displayName: d.displayName}); }
  catch (e: any) { if (e.code !== 'auth/uid-already-exists') throw e; }
  await db.runTransaction(async tx => {
    if (!(await authority(tx, uid)).dev) fail('permission-denied', 'Dev revogado; provisionamento pendente preservado');
    const old = (await tx.get(ref)).data(); if (old?.status === 'complete') return;
    tx.set(db.doc(`users/${target}`), {id: target, email: d.email, displayName: d.displayName, globalRole: d.globalRole || 'user', isActive: true, createdAt: stamp(), updatedAt: stamp()});
    if (d.globalRole === 'dev') tx.set(db.doc(`dev_roles/${target}`), {isActive: true, updatedBy: uid, updatedAt: stamp()});
    tx.update(ref, {status: 'complete'}); audit(tx, uid, 'adminCreateUser', target);
  }); return {uid: target};
});
export const stockCommand = callable('stockCommand', async (d, uid) => {
  const c = id(d.construtoraId), m = id(d.materialId), op = id(d.operationId);
  const type = d.type; if (!['entrada', 'saida', 'estorno', 'ajuste', 'abertura'].includes(type)) throw new Error('Tipo inválido');
  const quantity = type === 'estorno' ? 0 : decimalUnits(d.quantity, SCALE);
  if ((type === 'entrada' || type === 'saida') && quantity <= 0) throw new Error('Quantidade positiva obrigatória');
  const o = d.obraId ? id(d.obraId) : null, l = d.loteId ? id(d.loteId) : null;
  if (type === 'saida' && !o || l && !o || d.apropriacaoLote === true && !l) throw new Error('Destino obrigatório');
  const payload = {
    m, type, quantity, o, l,
    reason: d.reason || d.observacao || '',
    reversalId: d.reversalId || null,
    evidence: d.evidence || null,
    nfNumber: d.nfNumber || null,
    fornecedor: d.fornecedor || null,
    apropriacaoLote: d.apropriacaoLote === true,
    valorItensCentavos: typeof d.valorItensCentavos === 'number' ? Math.round(d.valorItensCentavos) : null,
    freteCentavos: typeof d.freteCentavos === 'number' ? Math.round(d.freteCentavos) : null,
    despesasCentavos: typeof d.despesasCentavos === 'number' ? Math.round(d.despesasCentavos) : null,
    descontoCentavos: typeof d.descontoCentavos === 'number' ? Math.round(d.descontoCentavos) : null,
    custoTotalCentavos: typeof d.custoTotalCentavos === 'number' ? Math.round(d.custoTotalCentavos) : null,
    custoUnitarioCentavos: typeof d.custoUnitarioCentavos === 'number' ? Math.round(d.custoUnitarioCentavos) : null,
  };
  if (payload.custoTotalCentavos !== null && payload.custoTotalCentavos < 0) throw new Error('Custo total não pode ser negativo');
  const h = hash(payload), command = db.doc(`construtoras/${c}/commands/${hash([uid, op])}`), mat = db.doc(`construtoras/${c}/materiais/${m}`);
  return db.runTransaction(async tx => {
    const a = await authority(tx, uid, c, o || undefined); if (!a.can('estoque')) fail('permission-denied', 'Estoque não autorizado');
    if (['estorno', 'ajuste', 'abertura'].includes(type) && (!a.admin || typeof payload.reason !== 'string' || payload.reason.trim().length < 5 || typeof d.evidence !== 'string' || !d.evidence.trim())) fail('permission-denied', 'Correção exige administrador, motivo e evidência');
    const prior = (await tx.get(command)).data();
    if (prior) { if (prior.payloadHash !== h) fail('already-exists', 'operationId com conteúdo diferente'); return prior.result; }
    const material = (await tx.get(mat)).data(); if (!material || material.construtoraId !== c) fail('not-found', 'Material inválido');
    if (o && !(await tx.get(db.doc(`construtoras/${c}/obras/${o}`))).exists) fail('invalid-argument', 'Obra inválida');
    if (l && !(await tx.get(db.doc(`construtoras/${c}/obras/${o}/lotes/${l}`))).exists) fail('invalid-argument', 'Lote inválido');
    let balance = material!.quantityUnits;
    if (balance === undefined) {
      if (type !== 'abertura') fail('failed-precondition', 'Saldo legado exige reconciliação de abertura');
      balance = decimalUnits(material!.currentQuantity, SCALE);
      if (balance !== quantity) fail('failed-precondition', 'Abertura diverge do saldo legado');
    } else if (type === 'abertura') fail('already-exists', 'Saldo já reconciliado');
    if (!Number.isSafeInteger(balance) || balance < 0 || material!.quantityScale !== undefined && material!.quantityScale !== SCALE) fail('failed-precondition', 'Saldo inválido');
    let delta = type === 'saida' ? -quantity : type === 'abertura' ? 0 : quantity;
    let original: admin.firestore.DocumentReference | undefined;
    if (type === 'estorno') {
      original = mat.collection('movimentacoes').doc(id(d.reversalId));
      const old = (await tx.get(original)).data();
      if (!old || old.reversedBy || !['entrada', 'saida', 'ajuste'].includes(old.commandType) || !Number.isSafeInteger(old.deltaUnits)) fail('failed-precondition', 'Movimento não estornável');
      delta = -old!.deltaUnits;
    }
    const next = balance + delta;
    if (!Number.isSafeInteger(next) || next < 0) fail('failed-precondition', 'Saldo insuficiente ou fora do limite');
    const movementId = hash([uid, op]), result = {movementId, quantityUnits: next, quantityScale: SCALE};
    tx.update(mat, {quantityUnits: next, quantityScale: SCALE, currentQuantity: next / SCALE, schemaVersion: 2});
    tx.create(mat.collection('movimentacoes').doc(movementId), {
      id: movementId,
      materialId: m,
      type: delta < 0 ? 'saida' : 'entrada',
      commandType: type,
      quantity: Math.abs(delta) / SCALE,
      quantityUnits: Math.abs(delta),
      deltaUnits: delta,
      quantityScale: SCALE,
      date: admin.firestore.Timestamp.now(),
      responsavelId: uid,
      obraId: o,
      loteId: l,
      observacao: payload.reason,
      evidence: d.evidence || null,
      nfNumber: d.nfNumber || null,
      fornecedor: d.fornecedor || null,
      reversalId: payload.reversalId,
      openingBalanceUnits: type === 'abertura' ? balance : null,
      valorItensCentavos: payload.valorItensCentavos,
      freteCentavos: payload.freteCentavos,
      despesasCentavos: payload.despesasCentavos,
      descontoCentavos: payload.descontoCentavos,
      custoTotalCentavos: payload.custoTotalCentavos,
      custoUnitarioCentavos: payload.custoUnitarioCentavos,
    });
    if (original) tx.update(original, {reversedBy: movementId});
    tx.create(command, {payloadHash: h, result, actor: uid, at: stamp()}); audit(tx, uid, 'stockCommand', mat.path, {operationId: op, type});
    return result;
  });
});
export const payExpense = callable('payExpense', async (d, uid) => {
  const c = id(d.construtoraId), expenseId = id(d.despesaId), op = id(d.operationId);
  const ref = db.doc(`construtoras/${c}/despesas/${expenseId}`), command = db.doc(`construtoras/${c}/commands/${hash([uid, op])}`), h = hash({action: 'payExpense', expenseId});
  return db.runTransaction(async tx => {
    if (!(await authority(tx, uid, c)).can('financeiro')) fail('permission-denied', 'Financeiro não autorizado');
    const prior = (await tx.get(command)).data(); if (prior) { if (prior.payloadHash !== h) fail('already-exists', 'Operação divergente'); return prior.result; }
    const expense = (await tx.get(ref)).data(); if (!expense || expense.construtoraId !== c) fail('not-found', 'Despesa ausente');
    const cents = expense!.valorEmCentavos ?? decimalUnits(expense!.valor, 100, true);
    if (!Number.isSafeInteger(cents) || cents <= 0) throw new Error('Valor inválido');
    const paymentDate = expense!.status === 'pago' ? expense!.dataPagamento : admin.firestore.Timestamp.now();
    if (!paymentDate) fail('failed-precondition', 'Pagamento legado sem data exige revisão');
    const result = {despesaId: expenseId, status: 'pago'};
    tx.update(ref, {status: 'pago', dataPagamento: paymentDate, valorEmCentavos: cents, schemaVersion: 2});
    tx.create(command, {payloadHash: h, result, actor: uid, at: stamp()}); audit(tx, uid, 'payExpense', ref.path); return result;
  });
});
export const finalizeDiario = callable('finalizeDiario', async (d, uid) => {
  const c = id(d.construtoraId), o = id(d.obraId), op = id(d.operationId), diaryId = id(d.diario?.id);
  const legacy = await db.runTransaction(async tx => {
    if (!(await authority(tx, uid, c, o)).can('diario')) fail('permission-denied', 'Diário não autorizado');
    return (await tx.get(db.doc(`construtoras/${c}/obras/${o}/diarios/${diaryId}`))).data();
  });
  const legacyPaths: string[] = [];
  for (const value of legacy?.photoUrls || []) {
    let path = value;
    if (value.startsWith('https://')) {
      const url = new URL(value);
      if (url.hostname !== 'firebasestorage.googleapis.com') throw new Error('URL legada exige revisão');
      const split = url.pathname.split('/o/'); if (split.length !== 2) throw new Error('URL legada inválida'); path = decodeURIComponent(split[1]);
    } else if (value.startsWith('gs://')) { path = value.slice(5).split('/').slice(1).join('/'); }
    if (!path.startsWith(`construtoras/${c}/obras/${o}/diarios/${diaryId}/`)) throw new Error('Referência legada fora do escopo');
    await admin.storage().bucket().file(path).getMetadata(); legacyPaths.push(path);
  }
  if (!Array.isArray(d.attachments) || d.attachments.length > 30) throw new Error('Anexos inválidos');
  const paths: string[] = [];
  // Storage objects are create-only. Finalization checks authenticated metadata and exact bytes/hash.
  for (const a of d.attachments) {
    const aid = id(a.id), path = `construtoras/${c}/obras/${o}/diarios/${diaryId}/${uid}/${aid}`;
    if (!Number.isSafeInteger(a.size) || a.size <= 0 || a.size > 10 * 1024 * 1024 || !/^[a-f0-9]{64}$/.test(a.sha256)) throw new Error('Integridade inválida');
    const file = admin.storage().bucket().file(path);
    const [meta] = await file.getMetadata();
    if (Number(meta.size) !== a.size || meta.metadata?.sha256 !== a.sha256 || !/^image\/(jpeg|png|webp)$/.test(meta.contentType || '')) fail('failed-precondition', 'Anexo incompleto');
    const [bytes] = await file.download();
    const {createHash} = await import('crypto');
    if (createHash('sha256').update(bytes).digest('hex') !== a.sha256) fail('failed-precondition', 'Hash do anexo divergente');
    paths.push(path);
  }
  if (new Set(paths).size !== paths.length) throw new Error('Anexo duplicado');
  const diary = d.diario;
  if (diary.construtoraId !== c || diary.obraId !== o || diary.responsavelId !== uid || typeof diary.observacoes !== 'string' || diary.observacoes.length > 20000 || !['sol', 'nublado', 'chuvaLeve', 'chuvaIntensa'].includes(diary.weather) || !Array.isArray(diary.efetivo) || diary.efetivo.some((e: any) => typeof e.role !== 'string' || !Number.isSafeInteger(e.count) || e.count < 0)) throw new Error('Diário inválido');
  const date = new Date(diary.date), created = new Date(diary.createdAt); if (!Number.isFinite(+date) || !Number.isFinite(+created)) throw new Error('Data inválida');
  const h = hash({diary, attachments: d.attachments}), ref = db.doc(`construtoras/${c}/obras/${o}/diarios/${diaryId}`), command = db.doc(`construtoras/${c}/commands/${hash([uid, op])}`);
  return db.runTransaction(async tx => {
    if (!(await authority(tx, uid, c, o)).can('diario')) fail('permission-denied', 'Diário não autorizado');
    const prior = (await tx.get(command)).data(); if (prior) { if (prior.payloadHash !== h) fail('already-exists', 'Operação divergente'); return prior.result; }
    if (!(await tx.get(db.doc(`construtoras/${c}/obras/${o}`))).exists) fail('not-found', 'Obra ausente');
    const old = (await tx.get(ref)).data(); if (old && !old.isPendingSync) fail('already-exists', 'Diário já confirmado');
    if (old && old.responsavelId !== uid) fail('permission-denied', 'Pendência de outro responsável');
    if (old && Array.isArray(old.localPhotoPaths) && old.localPhotoPaths.length !== d.attachments.length) fail('failed-precondition', 'Todos os anexos legados devem ser recuperados');
    if (hash(old?.photoUrls || []) !== hash(legacy?.photoUrls || [])) fail('aborted', 'Referências legadas mudaram; tente novamente');
    const confirmedPaths = [...legacyPaths, ...paths];
    const result = {diarioId: diaryId, status: 'synced'};
    tx.set(ref, {id: diaryId, construtoraId: c, obraId: o, date: admin.firestore.Timestamp.fromDate(date), weather: diary.weather, efetivo: diary.efetivo, observacoes: diary.observacoes, responsavelId: uid, createdAt: admin.firestore.Timestamp.fromDate(created), photoUrls: confirmedPaths, attachments: d.attachments, localPhotoPaths: [], isPendingSync: false, schemaVersion: 2});
    tx.create(command, {payloadHash: h, result, actor: uid, at: stamp()}); audit(tx, uid, 'finalizeDiario', ref.path); return result;
  });
});

export const processLogo = functions.storage.object().onFinalize(async (object) => {
  if (!object.name || !object.name.match(/^construtoras\/[^\/]+\/logos\/[^\/]+$/)) return;

  const bucket = admin.storage().bucket(object.bucket);
  const file = bucket.file(object.name);

  try {
    const [metadata] = await file.getMetadata();
    if (metadata.metadata?.processed === 'true') return;
    if (!metadata.contentType?.startsWith('image/')) return;

    const [buffer] = await file.download();
    const inputMeta = await sharp(buffer).metadata();
    const processedBuffer = await sharp(buffer)
      .resize({ width: 2000, height: 2000, fit: 'inside', withoutEnlargement: true })
      .toBuffer();

    const format = inputMeta.format;
    const contentType = format ? `image/${format}` : metadata.contentType;

    await file.save(processedBuffer, {
      metadata: {
        contentType,
        metadata: { ...metadata.metadata, processed: 'true' }
      }
    });
  } catch (err: any) {
    functions.logger.error('processLogo failed', {
      path: object.name,
      code: err?.code ?? null,
      error: err?.message ?? String(err)
    });
    if (err?.code === 404) return;
    if (err?.message && /input buffer|unsupported image format|corrupt|truncated/i.test(err.message)) return;
    throw err;
  }
});

export const listPublicConstrutoras = functions.https.onCall(async () => {
  try {
    const snap = await db.collection('construtoras').get();
    const construtoras = mapPublicConstrutoras(
      snap.docs.map(doc => ({id: doc.id, data: doc.data()}))
    );
    return {construtoras};
  } catch (error) {
    functions.logger.error('listPublicConstrutoras failed', error);
    throw new functions.https.HttpsError(
      'unavailable',
      'Não foi possível carregar as construtoras.'
    );
  }
});

export const adminCreateInvestidor = callable('adminCreateInvestidor', async (d, uid) => {
  const input = validateAdminCreateInvestidorInput(d);
  const c = input.construtoraId;

  await db.runTransaction(async tx => {
    const a = await authority(tx, uid, c);
    if (!isInvestidorAdminAuthority(a)) {
      fail('permission-denied', 'Sem permissão para cadastrar investidor nesta construtora.');
    }
    const construtoraSnap = await tx.get(db.doc(`construtoras/${c}`));
    if (!construtoraSnap.exists || construtoraSnap.data()?.isActive === false) {
      fail('not-found', 'Construtora não encontrada ou inativa.');
    }
  });

  let userRecord: admin.auth.UserRecord;
  try {
    userRecord = await admin.auth().createUser({
      email: input.email,
      password: input.senhaProvisoria,
      displayName: input.nome,
    });
  } catch (e: any) {
    if (e?.code === 'auth/email-already-exists') {
      fail('already-exists', 'Já existe uma conta cadastrada com este e-mail.');
    }
    if (e?.code === 'auth/invalid-password') {
      fail('invalid-argument', 'A senha provisória deve ter no mínimo 8 caracteres.');
    }
    throw e;
  }

  try {
    await db.runTransaction(async tx => {
      const a = await authority(tx, uid, c);
      if (!isInvestidorAdminAuthority(a)) {
        fail('permission-denied', 'Sem permissão para cadastrar investidor nesta construtora.');
      }
      const construtoraSnap = await tx.get(db.doc(`construtoras/${c}`));
      if (!construtoraSnap.exists || construtoraSnap.data()?.isActive === false) {
        fail('not-found', 'Construtora não encontrada ou inativa.');
      }

      tx.set(db.doc(`users/${userRecord.uid}`), {
        id: userRecord.uid,
        email: input.email,
        displayName: input.nome,
        globalRole: 'investidor',
        isActive: true,
        createdAt: stamp(),
        updatedAt: stamp(),
      });

      tx.set(db.doc(`investidores/${userRecord.uid}`), {
        uid: userRecord.uid,
        nome: input.nome,
        email: input.email,
        cpf: input.cpf,
        telefone: input.telefone,
        status_aprovacao: input.statusAprovacao,
        construtora_id: c,
        lotes_vinculados: [],
        docs_pendentes_count: 0,
        created_at: stamp(),
        updated_at: stamp(),
      });

      audit(tx, uid, 'adminCreateInvestidor', userRecord.uid, {
        construtoraId: c,
        statusAprovacao: input.statusAprovacao,
      });
    });
  } catch (err) {
    try {
      await admin.auth().deleteUser(userRecord.uid);
    } catch (_) {
      /* Rollback best-effort não deve mascarar a falha da transaction. */
    }
    throw err;
  }

  return {
    ok: true,
    uid: userRecord.uid,
    email: input.email,
    nome: input.nome,
    statusAprovacao: input.statusAprovacao,
    senhaProvisoria: input.senhaProvisoria,
  };
});
