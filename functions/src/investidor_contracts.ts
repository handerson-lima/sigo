import {randomBytes} from 'crypto';
import {active, id, moduleName} from './contracts';

export interface PublicConstrutoraItem {
  id: string;
  nome: string;
}

export interface AdminCreateInvestidorInput {
  construtoraId: string;
  nome: string;
  email: string;
  cpf: string;
  telefone: string;
  statusAprovacao: 'aprovado' | 'pendente';
  senhaProvisoria: string;
}

const UPPER = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
const LOWER = 'abcdefghijkmnopqrstuvwxyz';
const DIGITS = '23456789';
const ALL = `${UPPER}${LOWER}${DIGITS}`;

function randomIndex(max: number): number {
  const limit = Math.floor(256 / max) * max;
  let byte = randomBytes(1)[0];
  while (byte >= limit) {
    byte = randomBytes(1)[0];
  }
  return byte % max;
}

export function mapPublicConstrutoras(
  docs: Array<{id: string; data: Record<string, any> | undefined}>
): PublicConstrutoraItem[] {
  return docs
    .filter(({data}) => data?.isActive !== false)
    .map(({id: docId, data}) => ({
      id: docId,
      nome: typeof data?.name === 'string' && data.name.trim() ? data.name.trim() : docId,
    }))
    .sort((a, b) => a.nome.localeCompare(b.nome, 'pt-BR', {sensitivity: 'base'}));
}

export function isInvestidorAdminAuthority(a: {
  dev: boolean;
  admin: boolean;
  cm?: Record<string, any>;
}): boolean {
  const cmModules = Array.isArray(a.cm?.modules)
    ? a.cm!.modules.map(moduleName)
    : [];
  return (
    a.dev ||
    a.admin ||
    (active(a.cm) &&
      (a.cm?.role === 'gestor' || cmModules.includes('investidores')))
  );
}

export function generateTemporaryPassword(length = 12): string {
  if (!Number.isInteger(length) || length < 8) {
    throw new Error('Comprimento mínimo da senha provisória é 8 caracteres');
  }

  const chars = [
    UPPER[randomIndex(UPPER.length)],
    LOWER[randomIndex(LOWER.length)],
    DIGITS[randomIndex(DIGITS.length)],
  ];

  for (let i = chars.length; i < length; i++) {
    chars.push(ALL[randomIndex(ALL.length)]);
  }

  for (let i = chars.length - 1; i > 0; i--) {
    const j = randomIndex(i + 1);
    const tmp = chars[i];
    chars[i] = chars[j];
    chars[j] = tmp;
  }

  return chars.join('');
}

export function validateAdminCreateInvestidorInput(d: any): AdminCreateInvestidorInput {
  const construtoraId = id(d?.construtoraId, 'construtoraId');

  if (typeof d?.nome !== 'string') {
    throw new Error('Nome do investidor obrigatório');
  }
  const nome = d.nome.trim();
  if (nome.length < 1 || nome.length > 200) {
    throw new Error('Nome do investidor deve ter entre 1 e 200 caracteres');
  }

  if (typeof d?.email !== 'string') {
    throw new Error('E-mail do investidor obrigatório');
  }
  const email = d.email.trim().toLowerCase();
  if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new Error('E-mail do investidor inválido');
  }

  const rawCpf = typeof d?.cpf === 'string' || typeof d?.cpf === 'number' ? String(d.cpf) : '';
  const cpf = rawCpf.replace(/\D/g, '');
  if (cpf.length !== 11) {
    throw new Error('CPF do investidor deve conter exatamente 11 dígitos');
  }

  if (typeof d?.telefone !== 'string') {
    throw new Error('Telefone do investidor obrigatório');
  }
  const telefone = d.telefone.trim();
  if (telefone.length < 8 || telefone.length > 30) {
    throw new Error('Telefone do investidor deve ter entre 8 e 30 caracteres');
  }

  let statusAprovacao: 'aprovado' | 'pendente' = 'aprovado';
  if (
    d?.statusAprovacao !== undefined &&
    d?.statusAprovacao !== null &&
    !(typeof d?.statusAprovacao === 'string' && d.statusAprovacao.trim() === '')
  ) {
    if (d.statusAprovacao !== 'aprovado' && d.statusAprovacao !== 'pendente') {
      throw new Error('statusAprovacao deve ser "aprovado" ou "pendente"');
    }
    statusAprovacao = d.statusAprovacao;
  }

  let senhaProvisoria: string;
  if (d?.senhaProvisoria === undefined || d?.senhaProvisoria === null) {
    senhaProvisoria = generateTemporaryPassword(12);
  } else if (typeof d.senhaProvisoria !== 'string') {
    throw new Error('Senha provisória inválida');
  } else if (d.senhaProvisoria.trim() === '') {
    senhaProvisoria = generateTemporaryPassword(12);
  } else {
    if (d.senhaProvisoria.length < 8 || d.senhaProvisoria.length > 128) {
      throw new Error('Senha provisória deve ter entre 8 e 128 caracteres');
    }
    senhaProvisoria = d.senhaProvisoria;
  }

  return {
    construtoraId,
    nome,
    email,
    cpf,
    telefone,
    statusAprovacao,
    senhaProvisoria,
  };
}
