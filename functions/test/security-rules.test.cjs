const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const crypto = require('node:crypto');
const path = require('node:path');
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails
} = require('@firebase/rules-unit-testing');
const {
  doc, getDoc, setDoc, updateDoc, deleteDoc, deleteField, writeBatch,
  collectionGroup, query, where, getDocs, collection, documentId
} = require('firebase/firestore');
const {
  ref, uploadBytes, getBytes, deleteObject
} = require('firebase/storage');

const root = path.resolve(__dirname, '../..');
const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8088';
const [fsH, fsP] = firestoreHost.split(':');
const storageHost = process.env.FIREBASE_STORAGE_EMULATOR_HOST || '127.0.0.1:9198';
const [stH, stP] = storageHost.split(':');
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST || '127.0.0.1:9098';

process.env.GCLOUD_PROJECT = 'demo-sigo';
process.env.FIRESTORE_EMULATOR_HOST = firestoreHost;
process.env.FIREBASE_AUTH_EMULATOR_HOST = authHost;
process.env.FIREBASE_STORAGE_EMULATOR_HOST = storageHost;
process.env.FIREBASE_CONFIG = JSON.stringify({
  projectId: 'demo-sigo',
  storageBucket: 'demo-sigo.appspot.com'
});

const admin = require(root + '/functions/node_modules/firebase-admin');
if (!admin.apps.length) {
  admin.initializeApp({
    projectId: 'demo-sigo',
    storageBucket: 'demo-sigo.appspot.com'
  });
}
const db = admin.firestore();
let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'demo-sigo',
    firestore: {
      host: fsH,
      port: Number(fsP),
      rules: fs.readFileSync(path.join(root, 'firestore.rules'), 'utf8')
    },
    storage: {
      host: stH,
      port: Number(stP),
      rules: fs.readFileSync(path.join(root, 'storage.rules'), 'utf8')
    }
  });

  await testEnv.clearFirestore();
  await admin.storage().bucket().deleteFiles({ force: true });

  const batch = db.batch();

  // 1. Usuários base e dev roles
  const users = [
    { id: 'dev_user', email: 'dev@sigo.test', globalRole: 'dev' },
    { id: 'admin_user', email: 'admin@construtora.test', globalRole: 'user' },
    { id: 'rh_user', email: 'rh@construtora.test', globalRole: 'user' },
    { id: 'stock_user', email: 'stock@construtora.test', globalRole: 'user' },
    { id: 'diary_user', email: 'diary@construtora.test', globalRole: 'user' },
    { id: 'inactive_user', email: 'inactive@construtora.test', globalRole: 'user' },
    { id: 'inactive_const_user', email: 'inactive.const@construtora.test', globalRole: 'user' },
    { id: 'legacy_user', email: 'legacy@construtora.test', globalRole: 'user' },
    { id: 'outsider_user', email: 'outsider@other.test', globalRole: 'user' }
  ];

  for (const u of users) {
    batch.set(db.doc(`users/${u.id}`), {
      id: u.id,
      email: u.email,
      displayName: u.id,
      globalRole: u.globalRole
    });
  }

  // dev_roles ativa para dev_user
  batch.set(db.doc('dev_roles/dev_user'), { isActive: true });

  // 2. Construtoras A e B
  batch.set(db.doc('construtoras/const_a'), { id: 'const_a', name: 'Construtora A' });
  batch.set(db.doc('construtoras/const_b'), { id: 'const_b', name: 'Construtora B' });
  // Construtora inativa (12.2) e construtora legada sem campo isActive
  batch.set(db.doc('construtoras/const_inativa'), { id: 'const_inativa', name: 'Construtora Inativa', isActive: false });
  batch.set(db.doc('construtoras/const_legacy'), { id: 'const_legacy', name: 'Construtora Legada' });

  // 3. Obras
  batch.set(db.doc('construtoras/const_a/obras/obra_1'), {
    id: 'obra_1',
    construtoraId: 'const_a',
    name: 'Obra 1'
  });
  batch.set(db.doc('construtoras/const_b/obras/obra_2'), {
    id: 'obra_2',
    construtoraId: 'const_b',
    name: 'Obra 2'
  });
  batch.set(db.doc('construtoras/const_inativa/obras/obra_inativa'), {
    id: 'obra_inativa',
    construtoraId: 'const_inativa',
    name: 'Obra da Inativa'
  });

  // 4. Membros da Construtora A
  batch.set(db.doc('construtoras/const_a/construtora_members/admin_user'), {
    userId: 'admin_user',
    isActive: true,
    isAdmin: true,
    isOwner: false,
    modules: []
  });
  batch.set(db.doc('construtoras/const_a/construtora_members/rh_user'), {
    userId: 'rh_user',
    isActive: true,
    isAdmin: false,
    isOwner: false,
    modules: ['rh']
  });
  batch.set(db.doc('construtoras/const_a/construtora_members/stock_user'), {
    userId: 'stock_user',
    isActive: true,
    isAdmin: false,
    isOwner: false,
    modules: ['estoque']
  });
  batch.set(db.doc('construtoras/const_a/construtora_members/diary_user'), {
    userId: 'diary_user',
    isActive: true,
    isAdmin: false,
    isOwner: false,
    modules: []
  });
  batch.set(db.doc('construtoras/const_a/construtora_members/inactive_user'), {
    userId: 'inactive_user',
    isActive: false,
    isAdmin: true,
    isOwner: false,
    modules: ['rh', 'estoque']
  });

  // 12.2 Membros de construtora inativa / legada (sem isActive)
  batch.set(db.doc('construtoras/const_inativa/construtora_members/inactive_const_user'), {
    userId: 'inactive_const_user',
    isActive: true,
    isAdmin: false,
    isOwner: false,
    modules: ['estoque']
  });
  batch.set(db.doc('construtoras/const_legacy/construtora_members/legacy_user'), {
    userId: 'legacy_user',
    isActive: true,
    isAdmin: false,
    isOwner: false,
    modules: []
  });

  // Membro de Obra
  batch.set(db.doc('construtoras/const_a/obras/obra_1/members/diary_user'), {
    userId: 'diary_user',
    isActive: true,
    isAdmin: false,
    modules: ['diario', 'lotes']
  });

  // 5. Dados base existentes para testes de leitura/imutabilidade
  batch.set(db.doc('construtoras/const_a/materiais/mat_existente'), {
    id: 'mat_existente',
    construtoraId: 'const_a',
    name: 'Cimento CP-II',
    unit: 'sc',
    currentQuantity: 50,
    quantityUnits: 50000,
    quantityScale: 1000,
    schemaVersion: 2
  });

  batch.set(db.doc('construtoras/const_inativa/materiais/mat_inativa'), {
    id: 'mat_inativa',
    construtoraId: 'const_inativa',
    name: 'Material Inativo',
    unit: 'un',
    currentQuantity: 0,
    quantityUnits: 0,
    quantityScale: 1000,
    schemaVersion: 2
  });

  batch.set(db.doc('construtoras/const_a/despesas/desp_existente'), {
    id: 'desp_existente',
    construtoraId: 'const_a',
    obraId: 'obra_1',
    descricao: 'Compra de Areia',
    valor: 150.0,
    valorEmCentavos: 15000,
    dataVencimento: '2026-09-30',
    dataPagamento: null,
    status: 'pendente',
    categoria: 'Material',
    responsavelId: 'admin_user',
    createdAt: new Date(),
    schemaVersion: 2
  });

  batch.set(db.doc('construtoras/const_a/obras/obra_1/diarios/diario_existente'), {
    id: 'diario_existente',
    construtoraId: 'const_a',
    obraId: 'obra_1',
    responsavelId: 'diary_user',
    date: '2026-09-17',
    isPendingSync: false
  });

  // 9. Rascunhos de importação (DXF/DWF/PDF) (loteamentos_drafts)
  batch.set(db.doc('loteamentos_drafts/draft_const_a'), {
    construtoraId: 'const_a',
    status: 'pendente',
    loteamento: { nome: 'Loteamento A' },
    items: []
  });
  batch.set(db.doc('loteamentos_drafts/draft_const_b'), {
    construtoraId: 'const_b',
    status: 'pendente',
    loteamento: { nome: 'Loteamento B' },
    items: []
  });

  await batch.commit();
});

after(async () => {
  await testEnv?.cleanup();
  await admin.app().delete();
});

// ==========================================
// 1. AUTENTICAÇÃO E DEV ROLE (dev_roles, users)
// ==========================================
test('1.1 Não autenticado tem acesso negado em leitura e escrita no Firestore', async () => {
  const unauth = testEnv.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(unauth, 'users/admin_user')));
  await assertFails(getDoc(doc(unauth, 'construtoras/const_a')));
  await assertFails(getDoc(doc(unauth, 'dev_roles/dev_user')));
  await assertFails(setDoc(doc(unauth, 'users/anon'), { id: 'anon' }));
});

test('1.2 Usuário comum não pode se promover a dev nem alterar dev_roles', async () => {
  const stockFs = testEnv.authenticatedContext('stock_user').firestore();
  await assertFails(updateDoc(doc(stockFs, 'users/stock_user'), { globalRole: 'dev' }));
  await assertFails(setDoc(doc(stockFs, 'dev_roles/stock_user'), { isActive: true }));
  // Mas pode atualizar seu próprio displayName
  await assertSucceeds(updateDoc(doc(stockFs, 'users/stock_user'), { displayName: 'Almoxarife Chefe' }));
});

test('1.3 Dev ativo tem permissão global de leitura', async () => {
  const devFs = testEnv.authenticatedContext('dev_user').firestore();
  await assertSucceeds(getDoc(doc(devFs, 'construtoras/const_a')));
  await assertSucceeds(getDoc(doc(devFs, 'construtoras/const_b')));
  await assertSucceeds(getDoc(doc(devFs, 'construtoras/const_a/materiais/mat_existente')));
  await assertSucceeds(getDoc(doc(devFs, 'dev_roles/dev_user')));
});

test('1.4 Dev ativo tem acesso irrestrito para visualizar e cadastrar fornecedores', async () => {
  const devFs = testEnv.authenticatedContext('dev_user').firestore();
  // Leitura da coleção de fornecedores
  await assertSucceeds(getDocs(collection(devFs, 'construtoras/const_a/fornecedores')));
  // Criação de fornecedor pelo dev
  await assertSucceeds(setDoc(doc(devFs, 'construtoras/const_a/fornecedores/forn_dev'), {
    id: 'forn_dev',
    construtoraId: 'const_a',
    razaoSocial: 'Fornecedor Teste Dev',
    documento: '12345678000195',
    status: 'ativo'
  }));
  // Leitura direta do documento criado
  await assertSucceeds(getDoc(doc(devFs, 'construtoras/const_a/fornecedores/forn_dev')));
});

// ==========================================
// 2. ISOLAMENTO CROSS-TENANT E MEMBRO INATIVO
// ==========================================
test('2.1 Membro da Construtora A não pode ler dados da Construtora B', async () => {
  const rhFs = testEnv.authenticatedContext('rh_user').firestore();
  await assertSucceeds(getDoc(doc(rhFs, 'construtoras/const_a')));
  await assertFails(getDoc(doc(rhFs, 'construtoras/const_b')));
  await assertFails(getDoc(doc(rhFs, 'construtoras/const_b/obras/obra_2')));
});

test('2.2 Membro inativo (isActive: false) tem qualquer acesso negado', async () => {
  const inactiveFs = testEnv.authenticatedContext('inactive_user').firestore();
  await assertFails(getDoc(doc(inactiveFs, 'construtoras/const_a')));
  await assertFails(getDoc(doc(inactiveFs, 'construtoras/const_a/materiais/mat_existente')));
  await assertFails(getDoc(doc(inactiveFs, 'construtoras/const_a/despesas/desp_existente')));
});

test('2.3 Membresias de construtora são protegidas contra escrita direta do cliente', async () => {
  const adminFs = testEnv.authenticatedContext('admin_user').firestore();
  await assertFails(setDoc(doc(adminFs, 'construtoras/const_a/construtora_members/hacker'), {
    userId: 'hacker',
    isActive: true,
    isAdmin: true
  }));
  await assertFails(deleteDoc(doc(adminFs, 'construtoras/const_a/construtora_members/stock_user')));
});

test('2.4 Membro ativo de construtora inativa não lê a construtora nem dados dela', async () => {
  const fs = testEnv.authenticatedContext('inactive_const_user').firestore();
  await assertFails(getDoc(doc(fs, 'construtoras/const_inativa')));
  await assertFails(getDoc(doc(fs, 'construtoras/const_inativa/obras/obra_inativa')));
  await assertFails(getDoc(doc(fs, 'construtoras/const_inativa/materiais/mat_inativa')));
});

test('2.5 Construtora sem campo isActive é tratada como ativa (legado)', async () => {
  const fs = testEnv.authenticatedContext('legacy_user').firestore();
  await assertSucceeds(getDoc(doc(fs, 'construtoras/const_legacy')));
});

test('2.6 Dev continua lendo construtora inativa', async () => {
  const devFs = testEnv.authenticatedContext('dev_user').firestore();
  await assertSucceeds(getDoc(doc(devFs, 'construtoras/const_inativa')));
  await assertSucceeds(getDoc(doc(devFs, 'construtoras/const_inativa/obras/obra_inativa')));
});

// ==========================================
// 3. RECURSOS HUMANOS (funcionários e equipes)
// ==========================================
test('3.1 Membro com módulo RH pode ler e cadastrar funcionários e equipes', async () => {
  const rhFs = testEnv.authenticatedContext('rh_user').firestore();
  const funcData = {
    id: 'func_1',
    construtoraId: 'const_a',
    nome: 'João Operário',
    cargo: 'Pedreiro',
    ativo: true
  };
  await assertSucceeds(setDoc(doc(rhFs, 'construtoras/const_a/funcionarios/func_1'), funcData));
  await assertSucceeds(getDoc(doc(rhFs, 'construtoras/const_a/funcionarios/func_1')));

  const eqData = {
    id: 'eq_1',
    construtoraId: 'const_a',
    nome: 'Equipe Alvenaria',
    liderId: 'func_1'
  };
  await assertSucceeds(setDoc(doc(rhFs, 'construtoras/const_a/equipes/eq_1'), eqData));
  await assertSucceeds(getDoc(doc(rhFs, 'construtoras/const_a/equipes/eq_1')));
});

test('3.2 Usuário sem módulo de RH não pode ler nem cadastrar funcionários', async () => {
  const stockFs = testEnv.authenticatedContext('stock_user').firestore();
  await assertFails(getDoc(doc(stockFs, 'construtoras/const_a/funcionarios/func_1')));
  await assertFails(setDoc(doc(stockFs, 'construtoras/const_a/funcionarios/func_bad'), {
    id: 'func_bad',
    construtoraId: 'const_a',
    nome: 'Invasor'
  }));
});

test('3.3 Exclusão de funcionário é sempre negada (imutabilidade)', async () => {
  const rhFs = testEnv.authenticatedContext('rh_user').firestore();
  await assertFails(deleteDoc(doc(rhFs, 'construtoras/const_a/funcionarios/func_1')));
});

// ==========================================
// 4. ALMOXARIFADO / ESTOQUE (materiais e movimentações)
// ==========================================
test('4.1 Membro com módulo estoque pode ler materiais', async () => {
  const stockFs = testEnv.authenticatedContext('stock_user').firestore();
  await assertSucceeds(getDoc(doc(stockFs, 'construtoras/const_a/materiais/mat_existente')));
});

test('4.2 Cadastro de material novo exige saldo zero e schema version 2', async () => {
  const stockFs = testEnv.authenticatedContext('stock_user').firestore();
  const validMat = {
    id: 'mat_valido',
    construtoraId: 'const_a',
    name: 'Tijolo 8 furos',
    unit: 'milheiro',
    currentQuantity: 0,
    quantityUnits: 0,
    quantityScale: 1000,
    schemaVersion: 2
  };
  await assertSucceeds(setDoc(doc(stockFs, 'construtoras/const_a/materiais/mat_valido'), validMat));

  // Violação: tentar criar material com saldo inicial diferente de zero
  const invalidSaldoMat = {
    ...validMat,
    id: 'mat_invalido',
    currentQuantity: 10,
    quantityUnits: 10000
  };
  await assertFails(setDoc(doc(stockFs, 'construtoras/const_a/materiais/mat_invalido'), invalidSaldoMat));
});

test('4.3 Atualização direta de saldo de material e escrita em movimentações são negadas', async () => {
  const stockFs = testEnv.authenticatedContext('stock_user').firestore();
  // Alteração de saldo direta rejeitada
  await assertFails(updateDoc(doc(stockFs, 'construtoras/const_a/materiais/mat_existente'), {
    currentQuantity: 999
  }));
  // Escrita em movimentações bloqueada para clientes
  await assertFails(setDoc(doc(stockFs, 'construtoras/const_a/materiais/mat_existente/movimentacoes/mov_1'), {
    type: 'entrada',
    quantity: 10
  }));
});

// ==========================================
// 5. FINANCEIRO (despesas)
// ==========================================
test('5.1 Apenas admin pode ler e criar despesas', async () => {
  const stockFs = testEnv.authenticatedContext('stock_user').firestore();
  const adminFs = testEnv.authenticatedContext('admin_user').firestore();

  // Membro comum não lê despesas
  await assertFails(getDoc(doc(stockFs, 'construtoras/const_a/despesas/desp_existente')));

  // Admin lê normalmente
  await assertSucceeds(getDoc(doc(adminFs, 'construtoras/const_a/despesas/desp_existente')));

  // Admin cria despesa com schema válido
  const validDesp = {
    id: 'desp_nova',
    construtoraId: 'const_a',
    obraId: 'obra_1',
    descricao: 'Locação Betoneira',
    valor: 450.0,
    valorEmCentavos: 45000,
    dataVencimento: '2026-10-05',
    dataPagamento: null,
    status: 'pendente',
    categoria: 'Equipamento',
    responsavelId: 'admin_user',
    createdAt: new Date(),
    schemaVersion: 2
  };
  await assertSucceeds(setDoc(doc(adminFs, 'construtoras/const_a/despesas/desp_nova'), validDesp));
});

test('5.2 Schema de despesa rejeita divergência entre centavos e float, e proíbe update/delete', async () => {
  const adminFs = testEnv.authenticatedContext('admin_user').firestore();
  const despDivergente = {
    id: 'desp_div',
    construtoraId: 'const_a',
    obraId: null,
    descricao: 'Teste',
    valor: 100.0,
    valorEmCentavos: 9999, // divergência proposital
    dataVencimento: '2026-10-01',
    dataPagamento: null,
    status: 'pendente',
    categoria: 'Outros',
    responsavelId: 'admin_user',
    createdAt: new Date(),
    schemaVersion: 2
  };
  await assertFails(setDoc(doc(adminFs, 'construtoras/const_a/despesas/desp_div'), despDivergente));

  // Imutabilidade: update e delete bloqueados
  await assertFails(updateDoc(doc(adminFs, 'construtoras/const_a/despesas/desp_existente'), { status: 'pago' }));
  await assertFails(deleteDoc(doc(adminFs, 'construtoras/const_a/despesas/desp_existente')));
});

// ==========================================
// 6. OBRAS E DIÁRIOS (imutabilidade do cliente)
// ==========================================
test('6.1 Diários de obra não permitem escrita direta pelo cliente (apenas backend callable)', async () => {
  const diaryFs = testEnv.authenticatedContext('diary_user').firestore();
  // Leitura permitida para membro da obra com módulo diario
  await assertSucceeds(getDoc(doc(diaryFs, 'construtoras/const_a/obras/obra_1/diarios/diario_existente')));
  // Escrita direta bloqueada
  await assertFails(setDoc(doc(diaryFs, 'construtoras/const_a/obras/obra_1/diarios/diario_novo'), {
    id: 'diario_novo',
    date: '2026-09-18'
  }));
});

// ==========================================
// 7. STORAGE RULES (Anexos e Imutabilidade)
// ==========================================
test('7.1 Upload de foto de diário válido com autorização, tamanho <= 10MB e sha256', async () => {
  const pathStorage = 'construtoras/const_a/obras/obra_1/diarios/diario_existente/diary_user/foto1';
  const imgBytes = Buffer.from([255, 216, 255, 224, 0, 16, 74, 70, 73, 70]); // JPEG magic header
  const sha = crypto.createHash('sha256').update(imgBytes).digest('hex');

  const storageMember = testEnv.authenticatedContext('diary_user').storage('gs://demo-sigo.appspot.com');
  const targetRef = ref(storageMember, pathStorage);

  // Upload bem-sucedido
  await assertSucceeds(uploadBytes(targetRef, imgBytes, {
    contentType: 'image/jpeg',
    customMetadata: {
      owner: 'diary_user',
      sha256: sha
    }
  }));

  // Leitura bem-sucedida pelo autor
  await assertSucceeds(getBytes(targetRef));

  // Leitura negada para outsider de outra construtora
  const storageOutsider = testEnv.authenticatedContext('outsider_user').storage('gs://demo-sigo.appspot.com');
  await assertFails(getBytes(ref(storageOutsider, pathStorage)));

  // Leitura permitida para dev
  const storageDev = testEnv.authenticatedContext('dev_user').storage('gs://demo-sigo.appspot.com');
  await assertSucceeds(getBytes(ref(storageDev, pathStorage)));
});

test('7.2 Storage rejeita tipo de arquivo inválido, metadata divergente ou tamanho excessivo', async () => {
  const badPath = 'construtoras/const_a/obras/obra_1/diarios/diario_existente/diary_user/bad_file';
  const storageMember = testEnv.authenticatedContext('diary_user').storage('gs://demo-sigo.appspot.com');

  // Tipo não imagem
  await assertFails(uploadBytes(ref(storageMember, badPath), Buffer.from('script shell'), {
    contentType: 'text/plain',
    customMetadata: {
      owner: 'diary_user',
      sha256: crypto.createHash('sha256').update(Buffer.from('script shell')).digest('hex')
    }
  }));

  // Metadata owner divergente do auth.uid
  const imgBytes = Buffer.from([255, 216, 255, 224]);
  await assertFails(uploadBytes(ref(storageMember, badPath), imgBytes, {
    contentType: 'image/jpeg',
    customMetadata: {
      owner: 'outro_usuario',
      sha256: crypto.createHash('sha256').update(imgBytes).digest('hex')
    }
  }));
});

test('7.3 Storage garante imutabilidade: update e delete bloqueados', async () => {
  const pathStorage = 'construtoras/const_a/obras/obra_1/diarios/diario_existente/diary_user/foto1';
  const storageMember = testEnv.authenticatedContext('diary_user').storage('gs://demo-sigo.appspot.com');
  const targetRef = ref(storageMember, pathStorage);

  // Sobrescrita (update) negada
  await assertFails(uploadBytes(targetRef, Buffer.from([255, 216, 255, 225]), {
    contentType: 'image/jpeg',
    customMetadata: {
      owner: 'diary_user',
      sha256: 'a'.repeat(64)
    }
  }));

  // Deleção negada
  await assertFails(deleteObject(targetRef));
});

test('7.4 Importação de loteamento aceita apenas DXF, DWF e PDF em loteamentos_drafts_uploads', async () => {
  const memberStorage = testEnv.authenticatedContext('diary_user').storage('gs://demo-sigo.appspot.com');
  const dxfBytes = Buffer.from('0\nSECTION\n2\nHEADER\n0\nENDSEC\n0\nEOF\n');
  const pdfBytes = Buffer.from('%PDF-1.4\n%%EOF\n');

  // DXF válido: MIME e extensão corretos no diretório do próprio uid
  await assertSucceeds(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/1_arquivo.dxf'),
    dxfBytes,
    { contentType: 'application/dxf' }
  ));

  // Extensão maiúscula DXF continua aceita
  await assertSucceeds(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/2_arquivo.DXF'),
    dxfBytes,
    { contentType: 'application/dxf' }
  ));

  // DWF válido: MIME e extensão corretos (minúsculo e maiúsculo)
  await assertSucceeds(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/3_arquivo.dwf'),
    dxfBytes,
    { contentType: 'application/x-dwf' }
  ));
  await assertSucceeds(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/4_arquivo.DWF'),
    dxfBytes,
    { contentType: 'application/x-dwf' }
  ));

  // PDF válido: MIME e extensão corretos (minúsculo e maiúsculo)
  await assertSucceeds(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/5_arquivo.pdf'),
    pdfBytes,
    { contentType: 'application/pdf' }
  ));
  await assertSucceeds(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/6_arquivo.PDF'),
    pdfBytes,
    { contentType: 'application/pdf' }
  ));

  // Pares MIME/extensão trocados são rejeitados
  await assertFails(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/7_trocado.dwf'),
    dxfBytes,
    { contentType: 'application/dxf' }
  ));
  await assertFails(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/8_trocado.dxf'),
    dxfBytes,
    { contentType: 'application/x-dwf' }
  ));
  await assertFails(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/9_trocado.pdf'),
    pdfBytes,
    { contentType: 'application/dxf' }
  ));
  await assertFails(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/10_trocado.dxf'),
    dxfBytes,
    { contentType: 'application/pdf' }
  ));

  // Formato não suportado (.dwg) continua rejeitado
  await assertFails(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/11_arquivo.dwg'),
    dxfBytes,
    { contentType: 'application/acad' }
  ));
  await assertFails(uploadBytes(
    ref(memberStorage, 'loteamentos_drafts_uploads/diary_user/12_arquivo.dwg'),
    dxfBytes,
    { contentType: 'application/pdf' }
  ));

  // Não é possível escrever no diretório de outro uid
  const outsiderStorage = testEnv.authenticatedContext('outsider_user').storage('gs://demo-sigo.appspot.com');
  await assertFails(uploadBytes(
    ref(outsiderStorage, 'loteamentos_drafts_uploads/diary_user/13_invasao.dxf'),
    dxfBytes,
    { contentType: 'application/dxf' }
  ));
  await assertFails(uploadBytes(
    ref(outsiderStorage, 'loteamentos_drafts_uploads/diary_user/14_invasao.pdf'),
    pdfBytes,
    { contentType: 'application/pdf' }
  ));
});

// ==========================================
// 8. LOGOS DA CONSTRUTORA (Story 3)
// ==========================================
test('8.1 Admin atualiza logoUrl com string; tipo não-string é negado', async () => {
  const adminFs = testEnv.authenticatedContext('admin_user').firestore();

  await assertSucceeds(updateDoc(doc(adminFs, 'construtoras/const_a'), {
    logoUrl: 'construtoras/const_a/logos/logo.png'
  }));

  await assertFails(updateDoc(doc(adminFs, 'construtoras/const_a'), {
    logoUrl: 12345
  }));

  await assertFails(updateDoc(doc(adminFs, 'construtoras/const_a'), {
    logoUrl: { path: 'construtoras/const_a/logos/x' }
  }));
});

test('8.2 Membro não-admin não pode atualizar logoUrl', async () => {
  const stockFs = testEnv.authenticatedContext('stock_user').firestore();
  await assertFails(updateDoc(doc(stockFs, 'construtoras/const_a'), {
    logoUrl: 'construtoras/const_a/logos/evil.png'
  }));
});

test('8.3 Upload de logo: admin aceita; não-admin, tipo inválido e metadata processed negados', async () => {
  const adminStorage = testEnv.authenticatedContext('admin_user').storage('gs://demo-sigo.appspot.com');
  const stockStorage = testEnv.authenticatedContext('stock_user').storage('gs://demo-sigo.appspot.com');
  const imgBytes = Buffer.from([255, 216, 255, 224, 0, 16, 74, 70, 73, 70]);

  await assertSucceeds(uploadBytes(ref(adminStorage, 'construtoras/const_a/logos/logo_ok'), imgBytes, {
    contentType: 'image/jpeg'
  }));

  await assertFails(uploadBytes(ref(stockStorage, 'construtoras/const_a/logos/logo_member'), imgBytes, {
    contentType: 'image/jpeg'
  }));

  await assertFails(uploadBytes(ref(adminStorage, 'construtoras/const_a/logos/logo_bad_type'), Buffer.from('script shell'), {
    contentType: 'text/plain'
  }));

  // Bypass do loop-guard: cliente não pode marcar processed=true no upload
  await assertFails(uploadBytes(ref(adminStorage, 'construtoras/const_a/logos/logo_bypass'), imgBytes, {
    contentType: 'image/jpeg',
    customMetadata: { processed: 'true' }
  }));
});

// ==========================================
// 9. RASCUNHOS DE IMPORTAÇÃO E HIERARQUIA ATÔMICA
// ==========================================
test('9.1 Rascunho de importação: membro da construtora lê/atualiza campos permitidos; campos bloqueados, create/delete e non-membro negados', async () => {
  const rhFs = testEnv.authenticatedContext('rh_user').firestore();

  // Membro ativo da construtora do rascunho lê e atualiza exclusivamente os campos permitidos.
  await assertSucceeds(getDoc(doc(rhFs, 'loteamentos_drafts/draft_const_a')));
  await assertSucceeds(updateDoc(doc(rhFs, 'loteamentos_drafts/draft_const_a'), {
    loteamento: { nome: 'Loteamento Revisado', cidade: 'Campinas' },
    targetLoteamentoId: 'lot_existente_1',
    items: [{ quadra: 'Q1', lote: 'L1', areaM2: 250 }],
    status: 'aprovado',
    consolidationRequestId: 'request-1',
    updatedAt: new Date()
  }));

  // Membro inativo e usuário de outra construtora não leem.
  const inactiveFs = testEnv.authenticatedContext('inactive_user').firestore();
  await assertFails(getDoc(doc(inactiveFs, 'loteamentos_drafts/draft_const_a')));
  const outsiderFs = testEnv.authenticatedContext('outsider_user').firestore();
  await assertFails(getDoc(doc(outsiderFs, 'loteamentos_drafts/draft_const_a')));

  // Cross-tenant: membro de const_a não lê o rascunho de const_b.
  await assertFails(getDoc(doc(rhFs, 'loteamentos_drafts/draft_const_b')));

  // Criação e exclusão são exclusivas do backend.
  await assertFails(setDoc(doc(rhFs, 'loteamentos_drafts/draft_novo'), {
    construtoraId: 'const_a',
    status: 'pendente'
  }));
  await assertFails(deleteDoc(doc(rhFs, 'loteamentos_drafts/draft_const_a')));

  // Campo legado `features` não pode mais ser atualizado.
  await assertFails(updateDoc(doc(rhFs, 'loteamentos_drafts/draft_const_a'), {
    features: [{ id: 'f1' }]
  }));

  // Não é possível mover o rascunho para outra construtora.
  await assertFails(updateDoc(doc(rhFs, 'loteamentos_drafts/draft_const_a'), {
    construtoraId: 'const_b'
  }));

  // Não é possível forjar campos internos da consolidação.
  await assertFails(updateDoc(doc(rhFs, 'loteamentos_drafts/draft_const_a'), {
    consolidationCompletedRequestId: 'forjado'
  }));
  await assertFails(updateDoc(doc(rhFs, 'loteamentos_drafts/draft_const_a'), {
    loteamentoName: 'forjado'
  }));

  // Dev mantém acesso global.
  const devFs = testEnv.authenticatedContext('dev_user').firestore();
  await assertSucceeds(getDoc(doc(devFs, 'loteamentos_drafts/draft_const_a')));
});

test('9.2 Criação atômica em WriteBatch de loteamento + quadra + lote + etapa por admin não-dev', async () => {
  const adminFs = testEnv.authenticatedContext('admin_user').firestore();

  // Batch atômico válido: todos pertencem a const_a com referências consistentes.
  const validBatch = writeBatch(adminFs);
  validBatch.set(doc(adminFs, 'loteamentos/lot_batch_1'), {
    id: 'lot_batch_1',
    construtoraId: 'const_a',
    nome: 'Residencial Batch'
  });
  validBatch.set(doc(adminFs, 'quadras/quad_batch_1'), {
    id: 'quad_batch_1',
    construtoraId: 'const_a',
    loteamentoId: 'lot_batch_1',
    nome: 'Quadra A'
  });
  validBatch.set(doc(adminFs, 'lotes/lote_batch_1'), {
    id: 'lote_batch_1',
    construtoraId: 'const_a',
    loteamentoId: 'lot_batch_1',
    quadraId: 'quad_batch_1',
    numero: '01'
  });
  validBatch.set(doc(adminFs, 'etapas/etapa_batch_1'), {
    id: 'etapa_batch_1',
    construtoraId: 'const_a',
    loteamentoId: 'lot_batch_1',
    quadraId: 'quad_batch_1',
    loteId: 'lote_batch_1',
    nome: 'Fundação'
  });
  await assertSucceeds(validBatch.commit());

  // Batch inválido: construtoraId da quadra diverge da construtora do loteamento.
  const divergentConstBatch = writeBatch(adminFs);
  divergentConstBatch.set(doc(adminFs, 'loteamentos/lot_batch_bad'), {
    id: 'lot_batch_bad',
    construtoraId: 'const_a',
    nome: 'Residencial Divergente'
  });
  divergentConstBatch.set(doc(adminFs, 'quadras/quad_batch_bad'), {
    id: 'quad_batch_bad',
    construtoraId: 'const_b',
    loteamentoId: 'lot_batch_bad',
    nome: 'Quadra Invasora'
  });
  await assertFails(divergentConstBatch.commit());

  // Batch inválido: loteamentoId do lote diverge da quadra criada no mesmo batch.
  const divergentParentBatch = writeBatch(adminFs);
  divergentParentBatch.set(doc(adminFs, 'loteamentos/lot_batch_2'), {
    id: 'lot_batch_2',
    construtoraId: 'const_a',
    nome: 'Residencial Batch 2'
  });
  divergentParentBatch.set(doc(adminFs, 'quadras/quad_batch_2'), {
    id: 'quad_batch_2',
    construtoraId: 'const_a',
    loteamentoId: 'lot_batch_2',
    nome: 'Quadra B'
  });
  divergentParentBatch.set(doc(adminFs, 'lotes/lote_batch_2'), {
    id: 'lote_batch_2',
    construtoraId: 'const_a',
    loteamentoId: 'lot_batch_1', // diverge de lot_batch_2
    quadraId: 'quad_batch_2',
    numero: '02'
  });
  await assertFails(divergentParentBatch.commit());
});

// ==========================================
// 10. CONTA DE USUÁRIO INATIVA E COMPATIBILIDADE (users/{uid}.isActive)
// ==========================================
test('10.1 Usuário com users/{uid}.isActive == false é bloqueado em todas as coleções (inclusive dev)', async () => {
  await db.doc('users/disabled_member').set({
    id: 'disabled_member',
    email: 'disabled.member@sigo.test',
    displayName: 'Desativado',
    globalRole: 'user',
    isActive: false
  });
  await db.doc('construtoras/const_a/construtora_members/disabled_member').set({
    userId: 'disabled_member',
    isActive: true,
    isAdmin: true,
    isOwner: false,
    modules: ['rh', 'estoque']
  });
  await db.doc('users/disabled_member/notifications/n1').set({
    title: 'Teste',
    read: false
  });

  await db.doc('users/disabled_dev').set({
    id: 'disabled_dev',
    email: 'disabled.dev@sigo.test',
    displayName: 'Dev Desativado',
    globalRole: 'dev',
    isActive: false
  });
  await db.doc('dev_roles/disabled_dev').set({ isActive: true });

  const memberFs = testEnv.authenticatedContext('disabled_member').firestore();
  await assertFails(getDoc(doc(memberFs, 'users/disabled_member')));
  await assertFails(updateDoc(doc(memberFs, 'users/disabled_member'), { displayName: 'Hack' }));
  await assertFails(getDoc(doc(memberFs, 'users/disabled_member/notifications/n1')));
  await assertFails(getDoc(doc(memberFs, 'construtoras/const_a')));
  await assertFails(getDoc(doc(memberFs, 'construtoras/const_a/materiais/mat_existente')));
  await assertFails(getDocs(query(
    collectionGroup(memberFs, 'construtora_members'),
    where('userId', '==', 'disabled_member'),
    where('isActive', '==', true)
  )));

  const devFs = testEnv.authenticatedContext('disabled_dev').firestore();
  await assertFails(getDoc(doc(devFs, 'construtoras/const_a')));
  await assertFails(getDoc(doc(devFs, 'dev_roles/disabled_dev')));
  await assertFails(getDoc(doc(devFs, 'users/admin_user')));

  // Storage também deve bloquear disabled_member e disabled_dev
  const imgBytes = Buffer.from([255, 216, 255, 224, 0, 16, 74, 70, 73, 70]);
  const pdfBytes = Buffer.from('%PDF-1.4\n%%EOF\n');
  const sha = crypto.createHash('sha256').update(imgBytes).digest('hex');

  const memberStorage = testEnv.authenticatedContext('disabled_member').storage('gs://demo-sigo.appspot.com');
  await assertFails(uploadBytes(ref(memberStorage, 'construtoras/const_a/logos/disabled_logo'), imgBytes, { contentType: 'image/jpeg' }));
  await assertFails(uploadBytes(ref(memberStorage, 'construtoras/const_a/obras/obra_1/diarios/diario_existente/disabled_member/f1'), imgBytes, {
    contentType: 'image/jpeg',
    customMetadata: { owner: 'disabled_member', sha256: sha }
  }));
  await assertFails(getBytes(ref(memberStorage, 'construtoras/const_a/obras/obra_1/diarios/diario_existente/diary_user/foto1')));
  await assertFails(uploadBytes(ref(memberStorage, 'loteamentos_drafts_uploads/disabled_member/blocked.pdf'), pdfBytes, { contentType: 'application/pdf' }));

  const devStorage = testEnv.authenticatedContext('disabled_dev').storage('gs://demo-sigo.appspot.com');
  await assertFails(uploadBytes(ref(devStorage, 'construtoras/const_a/logos/disabled_dev_logo'), imgBytes, { contentType: 'image/jpeg' }));
  await assertFails(getBytes(ref(devStorage, 'construtoras/const_a/obras/obra_1/diarios/diario_existente/diary_user/foto1')));
});

test('10.2 Ausência de users/{uid} ou de isActive é tratada como ativa e cliente não altera isActive', async () => {
  // stock_user foi criado sem campo isActive no before() e continua ativo
  const stockFs = testEnv.authenticatedContext('stock_user').firestore();
  await assertSucceeds(getDoc(doc(stockFs, 'construtoras/const_a/materiais/mat_existente')));
  await assertFails(updateDoc(doc(stockFs, 'users/stock_user'), { isActive: false }));

  // Storage também permite usuário sem campo isActive e usuário sem doc users/{uid}
  const pdfBytes = Buffer.from('%PDF-1.4\n%%EOF\n');
  const stockStorage = testEnv.authenticatedContext('stock_user').storage('gs://demo-sigo.appspot.com');
  await assertSucceeds(uploadBytes(ref(stockStorage, 'loteamentos_drafts_uploads/stock_user/ok.pdf'), pdfBytes, { contentType: 'application/pdf' }));
  const noDocStorage = testEnv.authenticatedContext('no_doc_storage_user').storage('gs://demo-sigo.appspot.com');
  await assertSucceeds(uploadBytes(ref(noDocStorage, 'loteamentos_drafts_uploads/no_doc_storage_user/ok.pdf'), pdfBytes, { contentType: 'application/pdf' }));

  // Novo usuário sem documento em users/{uid} consegue criar seu perfil com isActive: true, mas não com false
  const newFs = testEnv.authenticatedContext('brand_new_user', { email: 'new@sigo.test' }).firestore();
  await assertFails(setDoc(doc(newFs, 'users/brand_new_user'), {
    id: 'brand_new_user',
    email: 'new@sigo.test',
    displayName: 'Novo',
    globalRole: 'user',
    isActive: false
  }));
  await assertSucceeds(setDoc(doc(newFs, 'users/brand_new_user'), {
    id: 'brand_new_user',
    email: 'new@sigo.test',
    displayName: 'Novo',
    globalRole: 'user',
    isActive: true
  }));
});

// ==========================================
// 11. ACESSO E GESTÃO POR LOTEAMENTO / OBRA (hierarquia top-level)
// ==========================================
test('11.1 Setup de cenário de hierarquia por loteamento, legado obraId e papéis', async () => {
  const b = db.batch();

  // Usuários específicos da matriz I/O
  for (const [uid, email] of [
    ['admin_l1_user', 'admin.l1@construtora.test'],
    ['member_l1_user', 'member.l1@construtora.test'],
    ['legacy_obra_admin', 'legacy.obra@construtora.test'],
    ['operario_sem_vinculo', 'sem.vinculo@construtora.test']
  ]) {
    b.set(db.doc(`users/${uid}`), {
      id: uid,
      email,
      displayName: uid,
      globalRole: 'user',
      isActive: true
    });
    b.set(db.doc(`construtoras/const_a/construtora_members/${uid}`), {
      userId: uid,
      isActive: true,
      isAdmin: false,
      isOwner: false,
      modules: []
    });
  }

  // Obras espelho L1, L2 e obra_1 (legado já existente)
  b.set(db.doc('construtoras/const_a/obras/L1'), {
    id: 'L1',
    construtoraId: 'const_a',
    name: 'Loteamento L1'
  });
  b.set(db.doc('construtoras/const_a/obras/L2'), {
    id: 'L2',
    construtoraId: 'const_a',
    name: 'Loteamento L2'
  });

  // Vínculos em obras/*/members
  b.set(db.doc('construtoras/const_a/obras/L1/members/admin_l1_user'), {
    userId: 'admin_l1_user',
    isActive: true,
    isAdmin: true,
    modules: ['lotes']
  });
  b.set(db.doc('construtoras/const_a/obras/L1/members/member_l1_user'), {
    userId: 'member_l1_user',
    isActive: true,
    isAdmin: false,
    modules: ['lotes']
  });
  b.set(db.doc('construtoras/const_a/obras/obra_1/members/legacy_obra_admin'), {
    userId: 'legacy_obra_admin',
    isActive: true,
    isAdmin: true,
    modules: ['lotes']
  });

  // Loteamentos L1, L2 e L_legado (obraId: 'obra_1')
  b.set(db.doc('loteamentos/L1'), {
    id: 'L1',
    construtoraId: 'const_a',
    name: 'Loteamento 1'
  });
  b.set(db.doc('loteamentos/L2'), {
    id: 'L2',
    construtoraId: 'const_a',
    name: 'Loteamento 2'
  });
  b.set(db.doc('loteamentos/L_legado'), {
    id: 'L_legado',
    construtoraId: 'const_a',
    obraId: 'obra_1',
    name: 'Loteamento Legado'
  });

  // Hierarquia inicial em L1, L2 e L_legado
  for (const [lotId, prefix] of [['L1', 'l1'], ['L2', 'l2'], ['L_legado', 'leg']]) {
    b.set(db.doc(`quadras/q_${prefix}`), {
      id: `q_${prefix}`,
      construtoraId: 'const_a',
      loteamentoId: lotId,
      name: `Quadra ${prefix}`
    });
    b.set(db.doc(`lotes/lo_${prefix}`), {
      id: `lo_${prefix}`,
      construtoraId: 'const_a',
      loteamentoId: lotId,
      quadraId: `q_${prefix}`,
      name: `Lote ${prefix}`
    });
    b.set(db.doc(`etapas/et_${prefix}`), {
      id: `et_${prefix}`,
      construtoraId: 'const_a',
      loteamentoId: lotId,
      quadraId: `q_${prefix}`,
      loteId: `lo_${prefix}`,
      nome: 'Muro',
      ordem: 1
    });
    b.set(db.doc(`equipes/eq_${prefix}`), {
      id: `eq_${prefix}`,
      construtoraId: 'const_a',
      loteamentoId: lotId,
      quadraId: `q_${prefix}`,
      loteId: `lo_${prefix}`,
      etapaId: `et_${prefix}`,
      name: `Equipe ${prefix}`
    });
  }

  await b.commit();
});

test('11.2 ADMIN_LOTEAMENTO: lê e edita L1 e gerencia quadras/lotes/etapas/equipes em L1, mas não cria/deleta loteamentos', async () => {
  const adminL1Fs = testEnv.authenticatedContext('admin_l1_user').firestore();

  // Leitura direta e via query filtrada por documentId() in [L1]
  await assertSucceeds(getDoc(doc(adminL1Fs, 'loteamentos/L1')));
  const lotSnap = await assertSucceeds(getDocs(query(
    collection(adminL1Fs, 'loteamentos'),
    where('construtoraId', '==', 'const_a'),
    where(documentId(), 'in', ['L1'])
  )));
  assert.equal(lotSnap.docs.length, 1);
  assert.equal(lotSnap.docs[0].id, 'L1');

  // Queries filtradas de quadras, lotes e etapas
  const qEqSnap = await assertSucceeds(getDocs(query(
    collection(adminL1Fs, 'quadras'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L1')
  )));
  assert.ok(qEqSnap.docs.length >= 1);

  await assertSucceeds(getDocs(query(
    collection(adminL1Fs, 'quadras'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', 'in', ['L1'])
  )));
  await assertSucceeds(getDocs(query(
    collection(adminL1Fs, 'lotes'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L1')
  )));
  await assertSucceeds(getDocs(query(
    collection(adminL1Fs, 'lotes'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', 'in', ['L1'])
  )));
  await assertSucceeds(getDocs(query(
    collection(adminL1Fs, 'etapas'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L1'),
    where('quadraId', '==', 'q_l1'),
    where('loteId', '==', 'lo_l1')
  )));
  await assertSucceeds(getDoc(doc(adminL1Fs, 'equipes/eq_l1')));

  // Atualiza dados do próprio loteamento L1
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    name: 'Loteamento 1 Atualizado',
    cidade: 'Campinas'
  }));

  // Não pode alterar construtoraId, obraId, nem criar/deletar loteamentos
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    construtoraId: 'const_b'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    obraId: 'obra_hack'
  }));
  await assertFails(setDoc(doc(adminL1Fs, 'loteamentos/L_novo_admin_l1'), {
    id: 'L_novo_admin_l1',
    construtoraId: 'const_a',
    name: 'Não Permitido'
  }));
  await assertFails(deleteDoc(doc(adminL1Fs, 'loteamentos/L1')));

  // Cria, atualiza e deleta quadra, lote, etapa e equipe em L1 (inclusive batch atômico)
  const batchL1 = writeBatch(adminL1Fs);
  batchL1.set(doc(adminL1Fs, 'quadras/q_l1_new'), {
    id: 'q_l1_new',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    name: 'Quadra Nova'
  });
  batchL1.set(doc(adminL1Fs, 'lotes/lo_l1_new'), {
    id: 'lo_l1_new',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    quadraId: 'q_l1_new',
    name: 'Lote Novo'
  });
  batchL1.set(doc(adminL1Fs, 'etapas/et_l1_new'), {
    id: 'et_l1_new',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    quadraId: 'q_l1_new',
    loteId: 'lo_l1_new',
    nome: 'Fundação'
  });
  await assertSucceeds(batchL1.commit());

  await assertSucceeds(setDoc(doc(adminL1Fs, 'equipes/eq_l1_new'), {
    id: 'eq_l1_new',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    quadraId: 'q_l1_new',
    loteId: 'lo_l1_new',
    etapaId: 'et_l1_new',
    name: 'Equipe Nova'
  }));

  await assertSucceeds(updateDoc(doc(adminL1Fs, 'quadras/q_l1_new'), { name: 'Quadra Editada' }));
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'lotes/lo_l1_new'), { name: 'Lote Editado' }));
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'etapas/et_l1_new'), { nome: 'Cinza 1' }));
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'equipes/eq_l1_new'), { name: 'Equipe Editada' }));

  await assertSucceeds(deleteDoc(doc(adminL1Fs, 'equipes/eq_l1_new')));
  await assertSucceeds(deleteDoc(doc(adminL1Fs, 'etapas/et_l1_new')));
  await assertSucceeds(deleteDoc(doc(adminL1Fs, 'lotes/lo_l1_new')));
  await assertSucceeds(deleteDoc(doc(adminL1Fs, 'quadras/q_l1_new')));
});

test('11.3 CROSS_LOTEAMENTO: admin de L1 não lê, consulta globalmente nem escreve em L2', async () => {
  const adminL1Fs = testEnv.authenticatedContext('admin_l1_user').firestore();

  // Leitura direta em L2 e seus filhos negada
  await assertFails(getDoc(doc(adminL1Fs, 'loteamentos/L2')));
  await assertFails(getDoc(doc(adminL1Fs, 'quadras/q_l2')));
  await assertFails(getDoc(doc(adminL1Fs, 'lotes/lo_l2')));
  await assertFails(getDoc(doc(adminL1Fs, 'etapas/et_l2')));
  await assertFails(getDoc(doc(adminL1Fs, 'equipes/eq_l2')));

  // Queries globais sem filtro de loteamento falham com permission-denied
  await assertFails(getDocs(query(
    collection(adminL1Fs, 'loteamentos'),
    where('construtoraId', '==', 'const_a')
  )));
  await assertFails(getDocs(query(
    collection(adminL1Fs, 'quadras'),
    where('construtoraId', '==', 'const_a')
  )));
  await assertFails(getDocs(query(
    collection(adminL1Fs, 'lotes'),
    where('construtoraId', '==', 'const_a')
  )));
  await assertFails(getDocs(query(
    collection(adminL1Fs, 'quadras'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L2')
  )));

  // Escrita direta ou cruzada por FK em L2 negada
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L2'), { name: 'Invadido' }));
  await assertFails(setDoc(doc(adminL1Fs, 'quadras/q_l2_hack'), {
    id: 'q_l2_hack',
    construtoraId: 'const_a',
    loteamentoId: 'L2',
    name: 'Quadra Invasora'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'quadras/q_l2'), { name: 'Hack' }));
  await assertFails(deleteDoc(doc(adminL1Fs, 'lotes/lo_l2')));

  // Tentativa de forjar loteamentoId=L1 apontando quadraId de L2 é bloqueada por integridade de FK
  await assertFails(setDoc(doc(adminL1Fs, 'lotes/lo_cross_fk'), {
    id: 'lo_cross_fk',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    quadraId: 'q_l2',
    name: 'Lote Cross FK'
  }));
});

test('11.4 LEGADO_OBRA_ID: loteamento com obraId explícito (L_legado -> obra_1) libera acesso e escrita ao admin de obra_1', async () => {
  const legacyAdminFs = testEnv.authenticatedContext('legacy_obra_admin').firestore();

  // Lê L_legado via getDoc e query .where('obraId', 'in', ['obra_1'])
  await assertSucceeds(getDoc(doc(legacyAdminFs, 'loteamentos/L_legado')));
  const legSnap = await assertSucceeds(getDocs(query(
    collection(legacyAdminFs, 'loteamentos'),
    where('construtoraId', '==', 'const_a'),
    where('obraId', 'in', ['obra_1'])
  )));
  assert.equal(legSnap.docs.length, 1);
  assert.equal(legSnap.docs[0].id, 'L_legado');

  // Atualiza dados permitidos de L_legado, mas não pode alterar obraId
  await assertSucceeds(updateDoc(doc(legacyAdminFs, 'loteamentos/L_legado'), {
    name: 'Loteamento Legado Atualizado'
  }));
  await assertFails(updateDoc(doc(legacyAdminFs, 'loteamentos/L_legado'), {
    obraId: 'obra_outra'
  }));
  await assertFails(updateDoc(doc(legacyAdminFs, 'loteamentos/L_legado'), {
    obraId: null
  }));

  // Lê e escreve quadras/lotes/etapas/equipes de L_legado
  await assertSucceeds(getDocs(query(
    collection(legacyAdminFs, 'quadras'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L_legado')
  )));
  await assertSucceeds(getDocs(query(
    collection(legacyAdminFs, 'lotes'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', 'in', ['L_legado'])
  )));

  await assertSucceeds(setDoc(doc(legacyAdminFs, 'quadras/q_leg_new'), {
    id: 'q_leg_new',
    construtoraId: 'const_a',
    loteamentoId: 'L_legado',
    name: 'Quadra Legada Nova'
  }));
  await assertSucceeds(setDoc(doc(legacyAdminFs, 'lotes/lo_leg_new'), {
    id: 'lo_leg_new',
    construtoraId: 'const_a',
    loteamentoId: 'L_legado',
    quadraId: 'q_leg_new',
    name: 'Lote Legado Novo'
  }));
  await assertSucceeds(updateDoc(doc(legacyAdminFs, 'lotes/lo_leg_new'), { name: 'Lote Legado Editado' }));
  await assertSucceeds(deleteDoc(doc(legacyAdminFs, 'lotes/lo_leg_new')));
  await assertSucceeds(deleteDoc(doc(legacyAdminFs, 'quadras/q_leg_new')));

  // Não lê outro loteamento
  await assertFails(getDoc(doc(legacyAdminFs, 'loteamentos/L2')));
  await assertFails(getDoc(doc(legacyAdminFs, 'quadras/q_l2')));
});

test('11.5 OPERARIO_SEM_VINCULO: operário sem vínculo em obras/*/members tem acesso negado à hierarquia', async () => {
  const semVinculoFs = testEnv.authenticatedContext('operario_sem_vinculo').firestore();

  await assertFails(getDoc(doc(semVinculoFs, 'loteamentos/L1')));
  await assertFails(getDoc(doc(semVinculoFs, 'quadras/q_l1')));
  await assertFails(getDoc(doc(semVinculoFs, 'lotes/lo_l1')));
  await assertFails(getDoc(doc(semVinculoFs, 'etapas/et_l1')));
  await assertFails(getDoc(doc(semVinculoFs, 'equipes/eq_l1')));

  await assertFails(getDocs(query(
    collection(semVinculoFs, 'loteamentos'),
    where('construtoraId', '==', 'const_a')
  )));
  await assertFails(getDocs(query(
    collection(semVinculoFs, 'quadras'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L1')
  )));
  await assertFails(getDocs(query(
    collection(semVinculoFs, 'lotes'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L1')
  )));
});

test('11.6 Membro comum da obra (isAdmin: false, modules: [lotes]): apenas lê L1 e sua hierarquia; não cria/edita/deleta', async () => {
  const memberL1Fs = testEnv.authenticatedContext('member_l1_user').firestore();

  // Leitura permitida em L1
  await assertSucceeds(getDoc(doc(memberL1Fs, 'loteamentos/L1')));
  await assertSucceeds(getDocs(query(
    collection(memberL1Fs, 'loteamentos'),
    where('construtoraId', '==', 'const_a'),
    where(documentId(), 'in', ['L1'])
  )));
  await assertSucceeds(getDocs(query(
    collection(memberL1Fs, 'quadras'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L1')
  )));
  await assertSucceeds(getDocs(query(
    collection(memberL1Fs, 'lotes'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L1')
  )));
  await assertSucceeds(getDocs(query(
    collection(memberL1Fs, 'etapas'),
    where('construtoraId', '==', 'const_a'),
    where('loteamentoId', '==', 'L1'),
    where('quadraId', '==', 'q_l1'),
    where('loteId', '==', 'lo_l1')
  )));
  await assertSucceeds(getDoc(doc(memberL1Fs, 'equipes/eq_l1')));

  // Escritas negadas em L1
  await assertFails(updateDoc(doc(memberL1Fs, 'loteamentos/L1'), { name: 'Sem Permissão' }));
  await assertFails(setDoc(doc(memberL1Fs, 'quadras/q_l1_member'), {
    id: 'q_l1_member',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    name: 'Negada'
  }));
  await assertFails(updateDoc(doc(memberL1Fs, 'quadras/q_l1'), { name: 'Negada' }));
  await assertFails(deleteDoc(doc(memberL1Fs, 'quadras/q_l1')));
  await assertFails(updateDoc(doc(memberL1Fs, 'lotes/lo_l1'), { name: 'Negada' }));
  await assertFails(updateDoc(doc(memberL1Fs, 'etapas/et_l1'), { nome: 'Negada' }));
  await assertFails(updateDoc(doc(memberL1Fs, 'equipes/eq_l1'), { name: 'Negada' }));

  // Leitura em L2 negada
  await assertFails(getDoc(doc(memberL1Fs, 'loteamentos/L2')));
});

test('11.7 Obra inativa (isActive: false) bloqueia obraMember e obraAdmin na obra e na hierarquia', async () => {
  await db.doc('construtoras/const_a/obras/obra_inativa_a').set({
    id: 'obra_inativa_a',
    construtoraId: 'const_a',
    name: 'Obra Inativa A',
    isActive: false
  });
  await db.doc('construtoras/const_a/obras/obra_inativa_a/members/admin_l1_user').set({
    userId: 'admin_l1_user',
    isActive: true,
    isAdmin: true,
    modules: ['lotes']
  });
  await db.doc('loteamentos/obra_inativa_a').set({
    id: 'obra_inativa_a',
    construtoraId: 'const_a',
    name: 'Loteamento Obra Inativa'
  });
  await db.doc('quadras/q_obra_inativa').set({
    id: 'q_obra_inativa',
    construtoraId: 'const_a',
    loteamentoId: 'obra_inativa_a',
    name: 'Quadra Inativa'
  });

  const adminL1Fs = testEnv.authenticatedContext('admin_l1_user').firestore();
  await assertFails(getDoc(doc(adminL1Fs, 'construtoras/const_a/obras/obra_inativa_a')));
  await assertFails(getDoc(doc(adminL1Fs, 'loteamentos/obra_inativa_a')));
  await assertFails(getDoc(doc(adminL1Fs, 'quadras/q_obra_inativa')));
  await assertFails(updateDoc(doc(adminL1Fs, 'construtoras/const_a/obras/obra_inativa_a'), {
    name: 'Tentativa Reativar'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/obra_inativa_a'), {
    name: 'Tentativa Editar'
  }));
  await assertFails(setDoc(doc(adminL1Fs, 'quadras/q_obra_inativa_new'), {
    id: 'q_obra_inativa_new',
    construtoraId: 'const_a',
    loteamentoId: 'obra_inativa_a',
    name: 'Quadra Bloqueada'
  }));

  // Admin da construtora continua podendo ler/atualizar a obra inativa
  const adminFs = testEnv.authenticatedContext('admin_user').firestore();
  await assertSucceeds(getDoc(doc(adminFs, 'construtoras/const_a/obras/obra_inativa_a')));
  await assertSucceeds(updateDoc(doc(adminFs, 'construtoras/const_a/obras/obra_inativa_a'), {
    isActive: false,
    name: 'Obra Inativa A Renomeada'
  }));
});

test('11.8 obraAdmin atualiza apenas name em obras/{o}; outros campos ficam exclusivos de admin(c)', async () => {
  const adminL1Fs = testEnv.authenticatedContext('admin_l1_user').firestore();
  const memberL1Fs = testEnv.authenticatedContext('member_l1_user').firestore();
  const adminFs = testEnv.authenticatedContext('admin_user').firestore();

  // obraAdmin pode atualizar apenas name com string válida (1..200)
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'construtoras/const_a/obras/L1'), {
    name: 'Obra L1 Renomeada'
  }));

  // obraAdmin é bloqueado ao tentar alterar isActive, description, id, construtoraId ou campo extra
  await assertFails(updateDoc(doc(adminL1Fs, 'construtoras/const_a/obras/L1'), {
    isActive: false
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'construtoras/const_a/obras/L1'), {
    name: 'Nome Ok',
    description: 'Tentativa de descrição'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'construtoras/const_a/obras/L1'), {
    construtoraId: 'const_b'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'construtoras/const_a/obras/L1'), {
    name: ''
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'construtoras/const_a/obras/L1'), {
    name: 'x'.repeat(201)
  }));

  // Membro comum da obra não pode atualizar name
  await assertFails(updateDoc(doc(memberL1Fs, 'construtoras/const_a/obras/L1'), {
    name: 'Membro Não Atualiza'
  }));

  // Admin da construtora continua podendo atualizar outros campos além de name
  await assertSucceeds(updateDoc(doc(adminFs, 'construtoras/const_a/obras/L1'), {
    description: 'Descrição oficial da construtora',
    isActive: true
  }));
});

test('11.9 obraOnlyAdmin em loteamentos/{id} só edita metadados permitidos e respeita limites/imutabilidade', async () => {
  const adminL1Fs = testEnv.authenticatedContext('admin_l1_user').firestore();
  const adminFs = testEnv.authenticatedContext('admin_user').firestore();

  // Metadados editáveis permitidos (incluindo proprietário e responsável técnico)
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    name: 'Loteamento 1 Oficial',
    bairro: 'Centro',
    cidade: 'Campinas',
    uf: 'SP',
    proprietarioNome: 'João da Silva',
    proprietarioDocumento: '12345678901',
    responsavelTecnicoNome: 'Eng. Maria Souza',
    responsavelTecnicoRegistro: 'CREA-SP 123456',
    updatedAt: new Date().toISOString()
  }));

  // Campos protegidos contra obraOnlyAdmin: id, construtoraId, obraId, createdAt, totalLotes, campo extra
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    createdAt: '2025-01-01T00:00:00.000Z'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    id: 'L1_hack'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    construtoraId: 'const_b'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    obraId: 'obra_1'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    totalLotes: 999
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    extraMalicioso: 'hack'
  }));

  // Validação de limites/tipos: name vazio e strings além do limite rejeitados
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    name: ''
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    proprietarioNome: 'a'.repeat(201)
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'loteamentos/L1'), {
    responsavelTecnicoRegistro: 'r'.repeat(101)
  }));

  // Admin da construtora pode definir obraId em loteamento existente
  await assertSucceeds(updateDoc(doc(adminFs, 'loteamentos/L1'), {
    obraId: null
  }));
});

test('11.10 Update parcial em quadras/lotes/etapas/equipes preserva campos legados não tocados', async () => {
  const b = db.batch();
  b.set(db.doc('quadras/q_legacy_dirty'), {
    id: 'q_legacy_dirty',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    name: 'Quadra Legada',
    logradouroPadrao: 'l'.repeat(350), // acima de 300 em doc legado
    legacyExtra: { origem: 'importacao_v1' }
  });
  b.set(db.doc('lotes/lo_legacy_dirty'), {
    id: 'lo_legacy_dirty',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    quadraId: 'q_legacy_dirty',
    name: 'Lote Legado',
    logradouro: 12345, // tipo legado não-string
    areaTerrenoM2: 300
  });
  b.set(db.doc('etapas/et_legacy_dirty'), {
    id: 'et_legacy_dirty',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    quadraId: 'q_legacy_dirty',
    loteId: 'lo_legacy_dirty',
    nome: 'n'.repeat(250), // acima de 200 em doc legado
    ordem: 1
  });
  b.set(db.doc('equipes/eq_legacy_dirty'), {
    id: 'eq_legacy_dirty',
    construtoraId: 'const_a',
    loteamentoId: 'L1',
    quadraId: 'q_legacy_dirty',
    loteId: 'lo_legacy_dirty',
    etapaId: 'et_legacy_dirty',
    name: 'Equipe Legada',
    responsavelId: 'r'.repeat(150) // acima de 128 em doc legado
  });
  await b.commit();

  const adminL1Fs = testEnv.authenticatedContext('admin_l1_user').firestore();

  // Updates parciais que não tocam nos campos legados fora do padrão passam
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'quadras/q_legacy_dirty'), {
    name: 'Quadra Legada Atualizada'
  }));
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'lotes/lo_legacy_dirty'), {
    name: 'Lote Legado Atualizado'
  }));
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'etapas/et_legacy_dirty'), {
    equipeId: 'eq_rh_1',
    equipeNome: 'Equipe Alvenaria'
  }));
  await assertSucceeds(updateDoc(doc(adminL1Fs, 'equipes/eq_legacy_dirty'), {
    name: 'Equipe Legada Atualizada'
  }));

  // Se tentar modificar o campo fora do padrão com valor inválido, continua bloqueado
  await assertFails(updateDoc(doc(adminL1Fs, 'quadras/q_legacy_dirty'), {
    logradouroPadrao: 'l'.repeat(301)
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'lotes/lo_legacy_dirty'), {
    logradouro: 99999
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'etapas/et_legacy_dirty'), {
    nome: 'n'.repeat(201)
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'equipes/eq_legacy_dirty'), {
    responsavelId: 'r'.repeat(129)
  }));
});

test('11.11 construtoras/{c}/equipes/{e} permite leitura por member(c), mantendo escrita e funcionarios em rh(c)', async () => {
  const adminL1Fs = testEnv.authenticatedContext('admin_l1_user').firestore();
  const semVinculoFs = testEnv.authenticatedContext('operario_sem_vinculo').firestore();
  const outsiderFs = testEnv.authenticatedContext('outsider_user').firestore();

  // admin_l1_user e operario_sem_vinculo são member(const_a) -> leem equipes da construtora
  await assertSucceeds(getDoc(doc(adminL1Fs, 'construtoras/const_a/equipes/eq_1')));
  await assertSucceeds(getDocs(collection(adminL1Fs, 'construtoras/const_a/equipes')));
  await assertSucceeds(getDoc(doc(semVinculoFs, 'construtoras/const_a/equipes/eq_1')));

  // Usuário sem RH não cria/atualiza equipes nem lê funcionarios
  await assertFails(setDoc(doc(adminL1Fs, 'construtoras/const_a/equipes/eq_hack'), {
    id: 'eq_hack',
    construtoraId: 'const_a',
    nome: 'Equipe Não RH'
  }));
  await assertFails(updateDoc(doc(adminL1Fs, 'construtoras/const_a/equipes/eq_1'), {
    nome: 'Editado Sem RH'
  }));
  await assertFails(getDoc(doc(adminL1Fs, 'construtoras/const_a/funcionarios/func_1')));
  await assertFails(getDoc(doc(semVinculoFs, 'construtoras/const_a/funcionarios/func_1')));

  // Outsider não lê equipes de const_a
  await assertFails(getDoc(doc(outsiderFs, 'construtoras/const_a/equipes/eq_1')));
});

test('11.9 loteamentos: get de doc inexistente, queries por documentId()/obraId e loteamento só em obras/{l}', async () => {
  const adminL1Fs = testEnv.authenticatedContext('admin_l1_user').firestore();
  const memberL1Fs = testEnv.authenticatedContext('member_l1_user').firestore();
  const legacyFs = testEnv.authenticatedContext('legacy_obra_admin').firestore();
  const semVinculoFs = testEnv.authenticatedContext('operario_sem_vinculo').firestore();
  const anonFs = testEnv.unauthenticatedContext().firestore();

  // getDoc em loteamento inexistente: autenticado ativo permitido; anônimo negado
  await assertSucceeds(getDoc(doc(adminL1Fs, 'loteamentos/obra_so_em_obras')));
  await assertSucceeds(getDoc(doc(semVinculoFs, 'loteamentos/inexistente_xyz')));
  await assertFails(getDoc(doc(anonFs, 'loteamentos/inexistente_xyz')));

  // Query por documentId() in [L1] com construtoraId
  const byId = await assertSucceeds(getDocs(query(
    collection(memberL1Fs, 'loteamentos'),
    where('construtoraId', '==', 'const_a'),
    where(documentId(), 'in', ['L1'])
  )));
  assert.equal(byId.docs.length, 1);

  // Query por obraId in [obra_1] com construtoraId (legado)
  const byObra = await assertSucceeds(getDocs(query(
    collection(legacyFs, 'loteamentos'),
    where('construtoraId', '==', 'const_a'),
    where('obraId', 'in', ['obra_1'])
  )));
  assert.equal(byObra.docs.length, 1);
  assert.equal(byObra.docs[0].id, 'L_legado');

  // Sem vínculo: queries negadas
  await assertFails(getDocs(query(
    collection(semVinculoFs, 'loteamentos'),
    where('construtoraId', '==', 'const_a'),
    where(documentId(), 'in', ['L1'])
  )));
  await assertFails(getDocs(query(
    collection(semVinculoFs, 'loteamentos'),
    where('construtoraId', '==', 'const_a'),
    where('obraId', 'in', ['obra_1'])
  )));
});

// ==========================================
// 12. PORTAL DO INVESTIDOR (Firestore & Storage Rules)
// ==========================================
test('12.1 Setup e users/{uid}: auto-cadastro com globalRole investidor permitido e dev bloqueado', async () => {
  const b = db.batch();
  // Admin da const_b e gestor da const_a para testes multi-tenant
  b.set(db.doc('users/admin_b_user'), {
    id: 'admin_b_user',
    email: 'admin_b@construtora.test',
    globalRole: 'user',
    isActive: true
  });
  b.set(db.doc('construtoras/const_b/construtora_members/admin_b_user'), {
    userId: 'admin_b_user',
    isActive: true,
    isAdmin: true,
    isOwner: false,
    modules: []
  });
  b.set(db.doc('users/gestor_a_user'), {
    id: 'gestor_a_user',
    email: 'gestor_a@construtora.test',
    globalRole: 'user',
    isActive: true
  });
  b.set(db.doc('construtoras/const_a/construtora_members/gestor_a_user'), {
    userId: 'gestor_a_user',
    isActive: true,
    isAdmin: false,
    isOwner: false,
    role: 'gestor',
    modules: []
  });
  // Loteamento, quadra, lotes e etapas para testes de leitura do investidor
  b.set(db.doc('loteamentos/lot_inv_1'), {
    id: 'lot_inv_1',
    construtoraId: 'const_a',
    name: 'Residencial Investidor'
  });
  b.set(db.doc('quadras/q_inv_1'), {
    id: 'q_inv_1',
    construtoraId: 'const_a',
    loteamentoId: 'lot_inv_1',
    name: 'Quadra A'
  });
  b.set(db.doc('lotes/lote_inv_1'), {
    id: 'lote_inv_1',
    construtoraId: 'const_a',
    loteamentoId: 'lot_inv_1',
    quadraId: 'q_inv_1',
    name: 'Lote 01',
    progressoPercentual: 60
  });
  b.set(db.doc('lotes/lote_inv_outro'), {
    id: 'lote_inv_outro',
    construtoraId: 'const_a',
    loteamentoId: 'lot_inv_1',
    quadraId: 'q_inv_1',
    name: 'Lote 02',
    progressoPercentual: 20
  });
  b.set(db.doc('etapas/et_inv_1'), {
    id: 'et_inv_1',
    construtoraId: 'const_a',
    loteamentoId: 'lot_inv_1',
    quadraId: 'q_inv_1',
    loteId: 'lote_inv_1',
    nome: 'Muro',
    ordem: 1
  });
  b.set(db.doc('etapas/et_inv_outro'), {
    id: 'et_inv_outro',
    construtoraId: 'const_a',
    loteamentoId: 'lot_inv_1',
    quadraId: 'q_inv_1',
    loteId: 'lote_inv_outro',
    nome: 'Muro',
    ordem: 1
  });
  await b.commit();

  const inv1Fs = testEnv.authenticatedContext('inv_1', { email: 'inv1@invest.test' }).firestore();
  const invHackFs = testEnv.authenticatedContext('inv_hack', { email: 'hacker.dev@invest.test' }).firestore();

  // Auto-cadastro com globalRole: 'investidor' permitido
  await assertSucceeds(setDoc(doc(inv1Fs, 'users/inv_1'), {
    id: 'inv_1',
    email: 'inv1@invest.test',
    displayName: 'Investidor Um',
    globalRole: 'investidor',
    isActive: true,
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString()
  }));

  // Tentativa de auto-cadastro como 'dev' ou 'admin' bloqueada
  await assertFails(setDoc(doc(invHackFs, 'users/inv_hack'), {
    id: 'inv_hack',
    email: 'hacker.dev@invest.test',
    displayName: 'Hacker',
    globalRole: 'dev',
    isActive: true
  }));
  await assertFails(setDoc(doc(invHackFs, 'users/inv_hack'), {
    id: 'inv_hack',
    email: 'hacker.dev@invest.test',
    displayName: 'Hacker',
    globalRole: 'admin',
    isActive: true
  }));

  // [P1] Usuário público com e-mail contendo 'dev' NÃO pode criar dev_roles/{uid}
  await assertSucceeds(setDoc(doc(invHackFs, 'users/inv_hack'), {
    id: 'inv_hack',
    email: 'hacker.dev@invest.test',
    displayName: 'Hacker',
    globalRole: 'investidor',
    isActive: true
  }));
  await assertFails(setDoc(doc(invHackFs, 'dev_roles/inv_hack'), { isActive: true }));

  // [P2] Investidor NÃO pode ler collectionGroup('movimentacoes') de construtoras
  await db.doc('construtoras/const_a/materiais/mat_existente/movimentacoes/mov_seed_1').set({
    id: 'mov_seed_1',
    construtoraId: 'const_a',
    obraId: 'obra_1',
    type: 'entrada'
  });
  await assertFails(getDocs(collectionGroup(inv1Fs, 'movimentacoes')));
  await assertFails(getDoc(doc(inv1Fs, 'construtoras/const_a/materiais/mat_existente/movimentacoes/mov_seed_1')));
});

test('12.2 investidores/{uid}: auto-cadastro pendente, self-update seguro, isolamento e RBAC multi-tenant', async () => {
  const inv1Fs = testEnv.authenticatedContext('inv_1', { email: 'inv1@invest.test' }).firestore();
  const inv2Fs = testEnv.authenticatedContext('inv_2', { email: 'inv2@invest.test' }).firestore();
  const inv3Fs = testEnv.authenticatedContext('inv_3', { email: 'inv3@invest.test' }).firestore();
  const invBloqFs = testEnv.authenticatedContext('inv_bloq', { email: 'bloq@invest.test' }).firestore();
  const adminAFs = testEnv.authenticatedContext('admin_user').firestore();
  const gestorAFs = testEnv.authenticatedContext('gestor_a_user').firestore();
  const adminBFs = testEnv.authenticatedContext('admin_b_user').firestore();

  // Leitura getDoc em documento inexistente: próprio UID permitido, terceiro negado
  await assertSucceeds(getDoc(doc(adminAFs, 'investidores/admin_user')));
  await assertFails(getDoc(doc(inv2Fs, 'investidores/uid_inexistente')));

  // [P4] Admin de outra construtora NÃO pode criar investidores/{admin_user} para sequestrar conta
  await assertFails(setDoc(doc(adminBFs, 'investidores/admin_user'), {
    uid: 'admin_user',
    construtora_id: 'const_b',
    nome: 'Sequestro',
    email: 'admin@construtora.test',
    cpf: '11122233344',
    status_aprovacao: 'bloqueado',
    docs_pendentes_count: 0,
    lotes_vinculados: []
  }));

  // Auto-cadastro em construtora inexistente/inativa ou com campos extras deve falhar
  await assertFails(setDoc(doc(inv1Fs, 'investidores/inv_1'), {
    uid: 'inv_1',
    construtora_id: 'const_inexistente',
    nome: 'Investidor Um',
    email: 'inv1@invest.test',
    cpf: '12345678901',
    status_aprovacao: 'pendente',
    docs_pendentes_count: 0,
    lotes_vinculados: []
  }));
  await assertFails(setDoc(doc(inv1Fs, 'investidores/inv_1'), {
    uid: 'inv_1',
    construtora_id: 'const_inativa',
    nome: 'Investidor Um',
    email: 'inv1@invest.test',
    cpf: '12345678901',
    status_aprovacao: 'pendente',
    docs_pendentes_count: 0,
    lotes_vinculados: []
  }));
  await assertFails(setDoc(doc(inv1Fs, 'investidores/inv_1'), {
    uid: 'inv_1',
    construtora_id: 'const_a',
    nome: 'Investidor Um',
    email: 'inv1@invest.test',
    cpf: '12345678901',
    status_aprovacao: 'pendente',
    docs_pendentes_count: 0,
    lotes_vinculados: [],
    campo_extra_malicioso: 'payload'
  }));

  // Auto-cadastro como 'aprovado' ou com lotes_vinculados preenchido deve falhar
  await assertFails(setDoc(doc(inv1Fs, 'investidores/inv_1'), {
    uid: 'inv_1',
    construtora_id: 'const_a',
    nome: 'Investidor Um',
    email: 'inv1@invest.test',
    cpf: '12345678901',
    telefone: '11999999999',
    status_aprovacao: 'aprovado',
    docs_pendentes_count: 0,
    lotes_vinculados: []
  }));
  await assertFails(setDoc(doc(inv1Fs, 'investidores/inv_1'), {
    uid: 'inv_1',
    construtora_id: 'const_a',
    nome: 'Investidor Um',
    email: 'inv1@invest.test',
    cpf: '12345678901',
    telefone: '11999999999',
    status_aprovacao: 'pendente',
    docs_pendentes_count: 0,
    lotes_vinculados: ['lote_inv_1']
  }));

  // Auto-cadastro válido como 'pendente'
  await assertSucceeds(setDoc(doc(inv1Fs, 'investidores/inv_1'), {
    uid: 'inv_1',
    construtora_id: 'const_a',
    nome: 'Investidor Um',
    email: 'inv1@invest.test',
    cpf: '12345678901',
    telefone: '11999999999',
    status_aprovacao: 'pendente',
    docs_pendentes_count: 0,
    lotes_vinculados: [],
    created_at: new Date().toISOString(),
    updated_at: new Date().toISOString()
  }));

  // Auto-cadastro com e-mail em caixa diferente (case-insensitive) funciona
  await assertSucceeds(setDoc(doc(inv3Fs, 'investidores/inv_3'), {
    uid: 'inv_3',
    construtora_id: 'const_a',
    nome: 'Investidor Tres',
    email: 'Inv3@Invest.Test',
    cpf: '55566677788',
    status_aprovacao: 'pendente',
    docs_pendentes_count: 0,
    lotes_vinculados: []
  }));

  // Cadastro do inv_2 na const_a para testar isolamento entre investidores
  await assertSucceeds(setDoc(doc(inv2Fs, 'investidores/inv_2'), {
    uid: 'inv_2',
    construtora_id: 'const_a',
    nome: 'Investidor Dois',
    email: 'inv2@invest.test',
    cpf: '98765432100',
    telefone: '11888888888',
    status_aprovacao: 'pendente',
    docs_pendentes_count: 0,
    lotes_vinculados: []
  }));

  // Investidor bloqueado com lote vinculado para testar bloqueio em todas as regras
  await db.doc('investidores/inv_bloq').set({
    uid: 'inv_bloq',
    construtora_id: 'const_a',
    nome: 'Investidor Bloqueado',
    email: 'bloq@invest.test',
    cpf: '44455566677',
    telefone: '11911112222',
    status_aprovacao: 'bloqueado',
    docs_pendentes_count: 0,
    lotes_vinculados: ['lote_inv_1']
  });

  // Leitura: próprio investidor e admin/gestor de const_a leem; inv_2 e admin_b não leem
  await assertSucceeds(getDoc(doc(inv1Fs, 'investidores/inv_1')));
  await assertSucceeds(getDoc(doc(adminAFs, 'investidores/inv_1')));
  await assertSucceeds(getDoc(doc(gestorAFs, 'investidores/inv_1')));
  await assertSucceeds(getDocs(query(collection(adminAFs, 'investidores'), where('construtora_id', '==', 'const_a'))));
  await assertSucceeds(getDocs(query(collection(gestorAFs, 'investidores'), where('construtora_id', '==', 'const_a'))));
  await assertFails(getDoc(doc(inv2Fs, 'investidores/inv_1')));
  await assertFails(getDoc(doc(adminBFs, 'investidores/inv_1')));

  // Self-update permitido apenas em nome, telefone, dados_bancarios, updated_at
  await assertSucceeds(updateDoc(doc(inv1Fs, 'investidores/inv_1'), {
    nome: 'Investidor Um Silva',
    telefone: '11977777777',
    dados_bancarios: {
      banco: 'Itaú',
      agencia: '0001',
      conta: '12345-6',
      tipo_conta: 'corrente',
      chave_pix: 'inv1@invest.test',
      titular_cpf: '12345678901'
    },
    updated_at: new Date().toISOString()
  }));

  // Dados bancários inválidos (campos vazios) ou exclusão de nome falham
  await assertFails(updateDoc(doc(inv1Fs, 'investidores/inv_1'), {
    dados_bancarios: {
      banco: '',
      agencia: '0001',
      conta: '12345-6',
      tipo_conta: 'corrente',
      titular_cpf: '12345678901'
    }
  }));
  await assertFails(updateDoc(doc(inv1Fs, 'investidores/inv_1'), { nome: deleteField() }));

  // Investidor bloqueado NÃO consegue fazer self-update
  await assertFails(updateDoc(doc(invBloqFs, 'investidores/inv_bloq'), {
    telefone: '11900000000'
  }));

  // Investidor NÃO pode alterar status_aprovacao, cpf, construtora_id nem lotes_vinculados
  await assertFails(updateDoc(doc(inv1Fs, 'investidores/inv_1'), { status_aprovacao: 'aprovado' }));
  await assertFails(updateDoc(doc(inv1Fs, 'investidores/inv_1'), { cpf: '00000000000' }));
  await assertFails(updateDoc(doc(inv1Fs, 'investidores/inv_1'), { construtora_id: 'const_b' }));
  await assertFails(updateDoc(doc(inv1Fs, 'investidores/inv_1'), { lotes_vinculados: ['lote_inv_1'] }));

  // Admin de const_b NÃO pode aprovar investidor de const_a
  await assertFails(updateDoc(doc(adminBFs, 'investidores/inv_1'), { status_aprovacao: 'aprovado' }));

  // Admin ou gestor de const_a pode aprovar investidor de const_a (mas não alterar cpf, dados_bancarios nem email)
  await assertFails(updateDoc(doc(adminAFs, 'investidores/inv_1'), { cpf: '00000000000' }));
  await assertFails(updateDoc(doc(adminAFs, 'investidores/inv_1'), {
    dados_bancarios: {
      banco: 'Hacker Bank',
      agencia: '9999',
      conta: '99999-9',
      tipo_conta: 'corrente',
      titular_cpf: '12345678901'
    }
  }));
  await assertFails(updateDoc(doc(gestorAFs, 'investidores/inv_1'), { email: 'hacked@invest.test' }));
  await assertSucceeds(updateDoc(doc(adminAFs, 'investidores/inv_1'), {
    status_aprovacao: 'aprovado',
    lotes_vinculados: ['lote_inv_1']
  }));
});

test('12.3 aportes/{id}: isolamento por investidor_id, leitura/list e escrita restrita ao admin da construtora', async () => {
  const inv1Fs = testEnv.authenticatedContext('inv_1', { email: 'inv1@invest.test' }).firestore();
  const inv2Fs = testEnv.authenticatedContext('inv_2', { email: 'inv2@invest.test' }).firestore();
  const invBloqFs = testEnv.authenticatedContext('inv_bloq', { email: 'bloq@invest.test' }).firestore();
  const adminAFs = testEnv.authenticatedContext('admin_user').firestore();
  const gestorAFs = testEnv.authenticatedContext('gestor_a_user').firestore();
  const adminBFs = testEnv.authenticatedContext('admin_b_user').firestore();

  const aportePayload = {
    id: 'ap_1',
    construtora_id: 'const_a',
    investidor_id: 'inv_1',
    investidor_nome: 'Investidor Um Silva',
    empreendimento_id: 'lot_inv_1',
    lote_id: 'lote_inv_1',
    lote_identificacao: 'Q-A Lote 01',
    valor_aportado: 100000,
    taxa_retorno_percentual: 15,
    lucro_estimado: 15000,
    valor_total_receber: 115000,
    data_inicio: new Date('2026-01-01T00:00:00.000Z'),
    prazo_meses: 12,
    data_vencimento: new Date('2027-01-01T00:00:00.000Z'),
    status: 'ativo',
    created_at: new Date()
  };

  // Investidor e admin de const_b não podem criar aporte em const_a
  await assertFails(setDoc(doc(inv1Fs, 'aportes/ap_1'), aportePayload));
  await assertFails(setDoc(doc(adminBFs, 'aportes/ap_1'), aportePayload));

  // Admin de const_b NÃO pode injetar aporte usando construtora_id: const_b apontando para inv_1/lote_inv_1 de const_a
  await assertFails(setDoc(doc(adminBFs, 'aportes/ap_cross'), {
    ...aportePayload,
    id: 'ap_cross',
    construtora_id: 'const_b'
  }));

  // Admin de const_a rejeita contrato_storage_path fora do prefixo investidores/{uid}/contratos/...
  await assertFails(setDoc(doc(adminAFs, 'aportes/ap_bad_path'), {
    ...aportePayload,
    id: 'ap_bad_path',
    contrato_storage_path: 'investidores/inv_2/contratos/contrato.pdf'
  }));
  await assertFails(setDoc(doc(adminAFs, 'aportes/ap_bad_path2'), {
    ...aportePayload,
    id: 'ap_bad_path2',
    contrato_storage_path: 'construtoras/const_b/logos/x.pdf'
  }));

  // Admin e gestor de const_a criam aportes válidos (com e sem contrato_storage_path)
  await assertSucceeds(setDoc(doc(adminAFs, 'aportes/ap_1'), {
    ...aportePayload,
    contrato_storage_path: 'investidores/inv_1/contratos/contrato_ap_1.pdf'
  }));
  await assertSucceeds(setDoc(doc(gestorAFs, 'aportes/ap_gestor'), {
    ...aportePayload,
    id: 'ap_gestor'
  }));

  // Aporte para inv_2 (pendente) e inv_bloq (bloqueado) via admin SDK para testar bloqueio de leitura
  await db.doc('aportes/ap_inv2').set({ ...aportePayload, id: 'ap_inv2', investidor_id: 'inv_2' });
  await db.doc('aportes/ap_bloq').set({ ...aportePayload, id: 'ap_bloq', investidor_id: 'inv_bloq' });

  // inv_1 (aprovado) lê (get e list com where) seus próprios aportes
  await assertSucceeds(getDoc(doc(inv1Fs, 'aportes/ap_1')));
  const inv1List = await assertSucceeds(getDocs(query(
    collection(inv1Fs, 'aportes'),
    where('investidor_id', '==', 'inv_1')
  )));
  assert.equal(inv1List.docs.length, 2);

  // inv_2 (pendente) e inv_bloq (bloqueado) NÃO leem nem os próprios aportes (get nem list); admin_b não lê const_a
  await assertFails(getDoc(doc(inv2Fs, 'aportes/ap_inv2')));
  await assertFails(getDoc(doc(invBloqFs, 'aportes/ap_bloq')));
  await assertFails(getDocs(query(
    collection(inv2Fs, 'aportes'),
    where('investidor_id', '==', 'inv_2')
  )));
  await assertFails(getDocs(query(
    collection(invBloqFs, 'aportes'),
    where('investidor_id', '==', 'inv_bloq')
  )));
  await assertFails(getDoc(doc(inv2Fs, 'aportes/ap_1')));
  await assertFails(getDocs(query(
    collection(inv2Fs, 'aportes'),
    where('investidor_id', '==', 'inv_1')
  )));
  await assertFails(getDoc(doc(adminBFs, 'aportes/ap_1')));

  // inv_1 não pode atualizar; delete é proibido para admin (D2-A, apenas dev)
  await assertFails(updateDoc(doc(inv1Fs, 'aportes/ap_1'), { status: 'liquidado' }));
  await assertFails(deleteDoc(doc(adminAFs, 'aportes/ap_1')));

  // admin_a e gestor_a atualizam aporte vigente; created_at/id são imutáveis e data_vencimento não pode ser removida
  await assertFails(updateDoc(doc(adminAFs, 'aportes/ap_1'), { created_at: new Date('2020-01-01T00:00:00.000Z') }));
  await assertFails(updateDoc(doc(adminAFs, 'aportes/ap_1'), { data_vencimento: deleteField() }));
  await assertFails(updateDoc(doc(adminAFs, 'aportes/ap_1'), { id: 'ap_outro' }));
  await assertSucceeds(updateDoc(doc(adminAFs, 'aportes/ap_1'), { status: 'vencendo' }));
  await assertSucceeds(updateDoc(doc(gestorAFs, 'aportes/ap_gestor'), { status: 'liquidado' }));
  await assertFails(updateDoc(doc(adminAFs, 'aportes/ap_gestor'), { status: 'ativo' }));
});

test('12.4 documentos_investidor/{id}: envio como em_analise apenas aprovado e auditoria estrita pelo admin', async () => {
  const inv1Fs = testEnv.authenticatedContext('inv_1', { email: 'inv1@invest.test' }).firestore();
  const inv2Fs = testEnv.authenticatedContext('inv_2', { email: 'inv2@invest.test' }).firestore();
  const invBloqFs = testEnv.authenticatedContext('inv_bloq', { email: 'bloq@invest.test' }).firestore();
  const adminAFs = testEnv.authenticatedContext('admin_user').firestore();
  const gestorAFs = testEnv.authenticatedContext('gestor_a_user').firestore();
  const adminBFs = testEnv.authenticatedContext('admin_b_user').firestore();

  // D1-A: inv_2 (pendente) e inv_bloq (bloqueado) NÃO criam documentos_investidor
  await assertFails(setDoc(doc(inv2Fs, 'documentos_investidor/doc_pend'), {
    id: 'doc_pend',
    construtora_id: 'const_a',
    investidor_id: 'inv_2',
    tipo: 'cnh',
    nome_arquivo: 'cnh.pdf',
    storage_path: 'investidores/inv_2/documentos/cnh.pdf',
    status: 'em_analise',
    uploaded_at: new Date()
  }));
  await assertFails(setDoc(doc(invBloqFs, 'documentos_investidor/doc_bloq'), {
    id: 'doc_bloq',
    construtora_id: 'const_a',
    investidor_id: 'inv_bloq',
    tipo: 'cnh',
    nome_arquivo: 'cnh.pdf',
    storage_path: 'investidores/inv_bloq/documentos/cnh.pdf',
    status: 'em_analise',
    uploaded_at: new Date()
  }));

  // Investidor não pode criar documento já aprovado, com reviewed_by, construtora divergente, ou storage_path inválido/de terceiros
  await assertFails(setDoc(doc(inv1Fs, 'documentos_investidor/doc_bad_status'), {
    id: 'doc_bad_status',
    construtora_id: 'const_a',
    investidor_id: 'inv_1',
    tipo: 'cnh',
    nome_arquivo: 'cnh.pdf',
    storage_path: 'investidores/inv_1/documentos/cnh.pdf',
    status: 'aprovado',
    uploaded_at: new Date()
  }));
  await assertFails(setDoc(doc(inv1Fs, 'documentos_investidor/doc_bad_rev'), {
    id: 'doc_bad_rev',
    construtora_id: 'const_a',
    investidor_id: 'inv_1',
    tipo: 'cnh',
    nome_arquivo: 'cnh.pdf',
    storage_path: 'investidores/inv_1/documentos/cnh.pdf',
    status: 'em_analise',
    reviewed_by: 'admin_user',
    uploaded_at: new Date()
  }));
  await assertFails(setDoc(doc(inv1Fs, 'documentos_investidor/doc_bad_const'), {
    id: 'doc_bad_const',
    construtora_id: 'const_b',
    investidor_id: 'inv_1',
    tipo: 'cnh',
    nome_arquivo: 'cnh.pdf',
    storage_path: 'investidores/inv_1/documentos/cnh.pdf',
    status: 'em_analise',
    uploaded_at: new Date()
  }));
  await assertFails(setDoc(doc(inv1Fs, 'documentos_investidor/doc_bad_path'), {
    id: 'doc_bad_path',
    construtora_id: 'const_a',
    investidor_id: 'inv_1',
    tipo: 'cnh',
    nome_arquivo: 'cnh.pdf',
    storage_path: 'investidores/inv_2/documentos/cnh.pdf',
    status: 'em_analise',
    uploaded_at: new Date()
  }));

  // Admin de const_b NÃO pode injetar documento para inv_1 de const_a
  await assertFails(setDoc(doc(adminBFs, 'documentos_investidor/doc_cross'), {
    id: 'doc_cross',
    construtora_id: 'const_b',
    investidor_id: 'inv_1',
    tipo: 'cnh',
    nome_arquivo: 'cnh.pdf',
    storage_path: 'investidores/inv_1/documentos/cnh.pdf',
    status: 'em_analise',
    uploaded_at: new Date()
  }));

  // Admin de const_a NÃO cria documento já aprovado sem reviewed_by == request.auth.uid
  await assertFails(setDoc(doc(adminAFs, 'documentos_investidor/doc_admin_bad'), {
    id: 'doc_admin_bad',
    construtora_id: 'const_a',
    investidor_id: 'inv_1',
    tipo: 'contrato_assinado',
    nome_arquivo: 'contrato.pdf',
    storage_path: 'investidores/inv_1/contratos/contrato.pdf',
    status: 'aprovado',
    uploaded_at: new Date()
  }));

  // Investidor aprovado cria documento válido em 'em_analise'
  await assertSucceeds(setDoc(doc(inv1Fs, 'documentos_investidor/doc_1'), {
    id: 'doc_1',
    construtora_id: 'const_a',
    investidor_id: 'inv_1',
    tipo: 'cnh',
    nome_arquivo: 'cnh.pdf',
    storage_path: 'investidores/inv_1/documentos/cnh.pdf',
    status: 'em_analise',
    uploaded_at: new Date()
  }));

  // Leitura isolada
  await assertSucceeds(getDoc(doc(inv1Fs, 'documentos_investidor/doc_1')));
  await assertSucceeds(getDoc(doc(adminAFs, 'documentos_investidor/doc_1')));
  await assertSucceeds(getDoc(doc(gestorAFs, 'documentos_investidor/doc_1')));
  await assertFails(getDoc(doc(inv2Fs, 'documentos_investidor/doc_1')));
  await assertFails(getDoc(doc(adminBFs, 'documentos_investidor/doc_1')));

  // Investidor não pode aprovar nem deletar próprio documento; admin_b também bloqueado
  await assertFails(updateDoc(doc(inv1Fs, 'documentos_investidor/doc_1'), { status: 'aprovado' }));
  await assertFails(deleteDoc(doc(inv1Fs, 'documentos_investidor/doc_1')));
  await assertFails(updateDoc(doc(adminBFs, 'documentos_investidor/doc_1'), { status: 'aprovado' }));

  // Rejeição sem motivo, com reviewed_by falsificado ou alteração de uploaded_at falham
  await assertFails(updateDoc(doc(adminAFs, 'documentos_investidor/doc_1'), {
    status: 'rejeitado',
    reviewed_by: 'admin_user'
  }));
  await assertFails(updateDoc(doc(adminAFs, 'documentos_investidor/doc_1'), {
    status: 'rejeitado',
    motivo_rejeicao: 'Ilegível',
    reviewed_by: 'outro_admin'
  }));
  await assertFails(updateDoc(doc(adminAFs, 'documentos_investidor/doc_1'), {
    uploaded_at: new Date('2020-01-01T00:00:00.000Z')
  }));

  // Admin e gestor de const_a revisam o documento com integridade
  await assertSucceeds(updateDoc(doc(adminAFs, 'documentos_investidor/doc_1'), {
    status: 'rejeitado',
    motivo_rejeicao: 'Documento ilegível',
    reviewed_by: 'admin_user'
  }));
  await assertSucceeds(updateDoc(doc(gestorAFs, 'documentos_investidor/doc_1'), {
    status: 'aprovado',
    motivo_rejeicao: null,
    reviewed_by: 'gestor_a_user'
  }));
});

test('12.5 lotes, etapas e marcos_lote: leitura estrita para investidor aprovado e gestor de const_a', async () => {
  const inv1Fs = testEnv.authenticatedContext('inv_1', { email: 'inv1@invest.test' }).firestore();
  const inv2Fs = testEnv.authenticatedContext('inv_2', { email: 'inv2@invest.test' }).firestore(); // pendente sem lote
  const invPendComLoteFs = testEnv.authenticatedContext('inv_pend_lote', { email: 'pendlote@invest.test' }).firestore();
  const invBloqFs = testEnv.authenticatedContext('inv_bloq', { email: 'bloq@invest.test' }).firestore();
  const adminAFs = testEnv.authenticatedContext('admin_user').firestore();
  const gestorAFs = testEnv.authenticatedContext('gestor_a_user').firestore();
  const adminBFs = testEnv.authenticatedContext('admin_b_user').firestore();

  // Investidor pendente COM lote_inv_1 em lotes_vinculados (isola checagem status_aprovacao == 'aprovado')
  await db.doc('investidores/inv_pend_lote').set({
    uid: 'inv_pend_lote',
    construtora_id: 'const_a',
    nome: 'Investidor Pendente Com Lote',
    email: 'pendlote@invest.test',
    cpf: '33344455566',
    status_aprovacao: 'pendente',
    docs_pendentes_count: 0,
    lotes_vinculados: ['lote_inv_1']
  });

  // [P7] Gestor de const_a (sem módulo 'lotes') consegue ler lotes/etapas e publicar/atualizar marcos
  await assertSucceeds(getDoc(doc(gestorAFs, 'lotes/lote_inv_1')));
  await assertSucceeds(getDocs(query(collection(gestorAFs, 'lotes'), where('construtoraId', '==', 'const_a'))));
  await assertSucceeds(getDoc(doc(gestorAFs, 'etapas/et_inv_1')));

  // Admin e gestor de const_a publicam marco visível e marco oculto
  await assertSucceeds(setDoc(doc(adminAFs, 'marcos_lote/marco_vis'), {
    id: 'marco_vis',
    construtora_id: 'const_a',
    lote_id: 'lote_inv_1',
    titulo: 'Fundação Concluída',
    descricao: 'Etapa de fundação finalizada e aprovada.',
    categoria: 'obra',
    visivel_investidor: true,
    data_evento: new Date(),
    autor_id: 'admin_user'
  }));
  await assertSucceeds(setDoc(doc(gestorAFs, 'marcos_lote/marco_oculto'), {
    id: 'marco_oculto',
    construtora_id: 'const_a',
    lote_id: 'lote_inv_1',
    titulo: 'Ocorrência Interna',
    descricao: 'Nota interna de engenharia.',
    categoria: 'burocratico',
    visivel_investidor: false,
    data_evento: new Date(),
    autor_id: 'gestor_a_user'
  }));
  // autor_id e id são imutáveis no update de marcos_lote
  await assertFails(updateDoc(doc(adminAFs, 'marcos_lote/marco_vis'), { autor_id: 'outro_autor' }));
  await assertFails(updateDoc(doc(adminAFs, 'marcos_lote/marco_vis'), { id: 'marco_outro' }));

  // inv_1 (aprovado com lote_inv_1 em lotes_vinculados) lê lote_inv_1, etapas de lote_inv_1 e marco_vis
  await assertSucceeds(getDoc(doc(inv1Fs, 'lotes/lote_inv_1')));
  const etapasLote1 = await assertSucceeds(getDocs(query(
    collection(inv1Fs, 'etapas'),
    where('construtoraId', '==', 'const_a'),
    where('loteId', '==', 'lote_inv_1')
  )));
  assert.equal(etapasLote1.docs.length, 1);

  await assertSucceeds(getDoc(doc(inv1Fs, 'marcos_lote/marco_vis')));
  const marcosVisList = await assertSucceeds(getDocs(query(
    collection(inv1Fs, 'marcos_lote'),
    where('construtora_id', '==', 'const_a'),
    where('lote_id', '==', 'lote_inv_1'),
    where('visivel_investidor', '==', true)
  )));
  assert.equal(marcosVisList.docs.length, 1);

  // inv_1 NÃO lê marco oculto, NÃO lê lote_inv_outro nem etapas dele
  await assertFails(getDoc(doc(inv1Fs, 'marcos_lote/marco_oculto')));
  await assertFails(getDoc(doc(inv1Fs, 'lotes/lote_inv_outro')));
  await assertFails(getDocs(query(
    collection(inv1Fs, 'etapas'),
    where('construtoraId', '==', 'const_a'),
    where('loteId', '==', 'lote_inv_outro')
  )));

  // inv_2 (pendente sem lote), inv_pend_lote (pendente COM lote) e inv_bloq (bloqueado COM lote) NÃO leem lote, etapas nem marcos
  for (const fsCtx of [inv2Fs, invPendComLoteFs, invBloqFs]) {
    await assertFails(getDoc(doc(fsCtx, 'lotes/lote_inv_1')));
    await assertFails(getDoc(doc(fsCtx, 'etapas/et_inv_1')));
    await assertFails(getDocs(query(
      collection(fsCtx, 'etapas'),
      where('construtoraId', '==', 'const_a'),
      where('loteId', '==', 'lote_inv_1')
    )));
    await assertFails(getDoc(doc(fsCtx, 'marcos_lote/marco_vis')));
  }

  // Investidor e admin_b não podem escrever marcos de const_a (nem admin_b apontando para lote de const_a)
  await assertFails(setDoc(doc(inv1Fs, 'marcos_lote/marco_hack'), {
    id: 'marco_hack',
    construtora_id: 'const_a',
    lote_id: 'lote_inv_1',
    titulo: 'Hack',
    categoria: 'obra',
    visivel_investidor: true,
    data_evento: new Date(),
    autor_id: 'inv_1'
  }));
  await assertFails(setDoc(doc(adminBFs, 'marcos_lote/marco_hack'), {
    id: 'marco_hack',
    construtora_id: 'const_b',
    lote_id: 'lote_inv_1',
    titulo: 'Hack Cross',
    categoria: 'obra',
    visivel_investidor: true,
    data_evento: new Date(),
    autor_id: 'admin_b_user'
  }));
});

test('12.6 storage.rules (/investidores/{uid}/...): segregação contratos vs documentos, imutabilidade, gestor e bloqueio', async () => {
  const inv1Storage = testEnv.authenticatedContext('inv_1', { email: 'inv1@invest.test' }).storage();
  const inv2Storage = testEnv.authenticatedContext('inv_2', { email: 'inv2@invest.test' }).storage();
  const invBloqStorage = testEnv.authenticatedContext('inv_bloq', { email: 'bloq@invest.test' }).storage();
  const adminAStorage = testEnv.authenticatedContext('admin_user').storage();
  const gestorAStorage = testEnv.authenticatedContext('gestor_a_user').storage();
  const adminBStorage = testEnv.authenticatedContext('admin_b_user').storage();

  const pdfBytes = Buffer.from('%PDF-1.4\n1 0 obj\n<<>>\nendobj\n');
  const imgBytes = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);

  // Investidor aprovado envia PDF e imagem em documentos/ e lê
  const invPdfRef = ref(inv1Storage, 'investidores/inv_1/documentos/cnh.pdf');
  await assertSucceeds(uploadBytes(invPdfRef, pdfBytes, { contentType: 'application/pdf' }));
  await assertSucceeds(getBytes(invPdfRef));

  const invImgRef = ref(inv1Storage, 'investidores/inv_1/documentos/rg.png');
  await assertSucceeds(uploadBytes(invImgRef, imgBytes, { contentType: 'image/png' }));

  // Imutabilidade: investidor NÃO pode sobrescrever (update) nem deletar documento já enviado
  await assertFails(uploadBytes(invPdfRef, pdfBytes, { contentType: 'application/pdf' }));
  await assertFails(deleteObject(invPdfRef));

  // Investidor NÃO pode escrever na subpasta contratos/
  await assertFails(uploadBytes(
    ref(inv1Storage, 'investidores/inv_1/contratos/hack.pdf'),
    pdfBytes,
    { contentType: 'application/pdf' }
  ));

  // Investidor pendente (inv_2) e bloqueado (inv_bloq) NÃO podem enviar arquivos no próprio path
  await assertFails(uploadBytes(
    ref(inv2Storage, 'investidores/inv_2/documentos/cnh.pdf'),
    pdfBytes,
    { contentType: 'application/pdf' }
  ));
  await assertFails(uploadBytes(
    ref(invBloqStorage, 'investidores/inv_bloq/documentos/cnh.pdf'),
    pdfBytes,
    { contentType: 'application/pdf' }
  ));

  // MIME inválido e > 10MB rejeitados
  await assertFails(uploadBytes(
    ref(inv1Storage, 'investidores/inv_1/documentos/script.sh'),
    Buffer.from('#!/bin/sh'),
    { contentType: 'text/plain' }
  ));
  await assertFails(uploadBytes(
    ref(inv1Storage, 'investidores/inv_1/documentos/gigante.pdf'),
    Buffer.alloc(10 * 1024 * 1024 + 1),
    { contentType: 'application/pdf' }
  ));

  // Outro investidor e admin de outra construtora são bloqueados
  await assertFails(getBytes(ref(inv2Storage, 'investidores/inv_1/documentos/cnh.pdf')));
  await assertFails(uploadBytes(
    ref(inv2Storage, 'investidores/inv_1/documentos/hack.pdf'),
    pdfBytes,
    { contentType: 'application/pdf' }
  ));
  await assertFails(getBytes(ref(adminBStorage, 'investidores/inv_1/documentos/cnh.pdf')));
  await assertFails(uploadBytes(
    ref(adminBStorage, 'investidores/inv_1/contratos/hack.pdf'),
    pdfBytes,
    { contentType: 'application/pdf' }
  ));

  // Admin e gestor da construtora do investidor podem ler docs, subir novos contratos (imutáveis) e deletar; inv_1 pode ler contrato
  const contratoRefAdmin = ref(adminAStorage, 'investidores/inv_1/contratos/contrato_ap_1.pdf');
  const contratoRefGestor = ref(gestorAStorage, 'investidores/inv_1/contratos/contrato_ap_2.pdf');
  await assertSucceeds(getBytes(ref(adminAStorage, 'investidores/inv_1/documentos/cnh.pdf')));
  await assertSucceeds(getBytes(ref(gestorAStorage, 'investidores/inv_1/documentos/cnh.pdf')));
  await assertSucceeds(uploadBytes(contratoRefAdmin, pdfBytes, { contentType: 'application/pdf' }));
  await assertSucceeds(uploadBytes(contratoRefGestor, pdfBytes, { contentType: 'application/pdf' }));
  // Imutabilidade: nem admin pode sobrescrever contrato existente no mesmo path
  await assertFails(uploadBytes(contratoRefAdmin, pdfBytes, { contentType: 'application/pdf' }));
  await assertSucceeds(getBytes(ref(inv1Storage, 'investidores/inv_1/contratos/contrato_ap_1.pdf')));
  // Investidor NÃO pode sobrescrever contrato existente
  await assertFails(uploadBytes(ref(inv1Storage, 'investidores/inv_1/contratos/contrato_ap_1.pdf'), pdfBytes, { contentType: 'application/pdf' }));
  await assertSucceeds(deleteObject(contratoRefAdmin));
  await assertSucceeds(deleteObject(contratoRefGestor));
});

test('13.1 collectionGroup(validacoes): leitura consolidada por obra com isolamento multi-tenant', async () => {
  await db.doc('construtoras/const_a/obras/obra_1/lotes/lote_val_1/validacoes/val_a1').set({
    id: 'val_a1',
    construtoraId: 'const_a',
    obraId: 'obra_1',
    loteId: 'lote_val_1',
    status: 'reprovado'
  });
  await db.doc('construtoras/const_b/obras/obra_2/lotes/lote_val_2/validacoes/val_b1').set({
    id: 'val_b1',
    construtoraId: 'const_b',
    obraId: 'obra_2',
    loteId: 'lote_val_2',
    status: 'aprovado'
  });

  const adminAFs = testEnv.authenticatedContext('admin_user').firestore();
  const obraMemberAFs = testEnv.authenticatedContext('diary_user').firestore();
  const centralOnlyAFs = testEnv.authenticatedContext('rh_user').firestore();
  const adminBFs = testEnv.authenticatedContext('admin_b_user').firestore();

  // Permitido: admin(const_a) e obraMember(const_a, obra_1) com filtro por construtoraId e obraId
  await assertSucceeds(getDocs(query(
    collectionGroup(adminAFs, 'validacoes'),
    where('construtoraId', '==', 'const_a'),
    where('obraId', '==', 'obra_1')
  )));
  await assertSucceeds(getDocs(query(
    collectionGroup(obraMemberAFs, 'validacoes'),
    where('construtoraId', '==', 'const_a'),
    where('obraId', '==', 'obra_1')
  )));

  // Negado: usuário cross-tenant (const_b) tentando consultar obra_1 da const_a
  await assertFails(getDocs(query(
    collectionGroup(adminBFs, 'validacoes'),
    where('construtoraId', '==', 'const_a'),
    where('obraId', '==', 'obra_1')
  )));

  // Negado: membro central da construtora sem vínculo em obra_1
  await assertFails(getDocs(query(
    collectionGroup(centralOnlyAFs, 'validacoes'),
    where('construtoraId', '==', 'const_a'),
    where('obraId', '==', 'obra_1')
  )));

  // Negado: consulta collectionGroup sem filtros de construtoraId/obraId
  await assertFails(getDocs(collectionGroup(adminAFs, 'validacoes')));
  await assertFails(getDocs(collectionGroup(obraMemberAFs, 'validacoes')));
});
