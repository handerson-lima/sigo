import {createHash} from 'crypto';
export const SCALE = 1000;
export function id(value: unknown, label = 'id'): string {
  if (typeof value !== 'string' || !/^[A-Za-z0-9_-]{1,128}$/.test(value)) throw new Error(`${label} inválido`);
  return value;
}
export function decimalUnits(value: unknown, scale: number, round = false): number {
  if (typeof value !== 'number' && typeof value !== 'string') throw new Error('Valor inválido');
  const text = String(value);
  if (!/^-?\d+(\.\d+)?$/.test(text)) throw new Error('Decimal inválido');
  const negative = text.startsWith('-');
  const [whole, fraction = ''] = text.replace('-', '').split('.');
  const digits = Math.log10(scale);
  const kept = (fraction + '0'.repeat(digits)).slice(0, digits);
  if (!round && /[1-9]/.test(fraction.slice(digits))) throw new Error('Precisão excedida');
  let units = Number(whole) * scale + Number(kept);
  if (round && Number(fraction[digits] || 0) >= 5) units++;
  units *= negative ? -1 : 1;
  if (!Number.isSafeInteger(units)) throw new Error('Valor fora do limite');
  return units;
}
export function canonical(value: any): string {
  if (Array.isArray(value)) return `[${value.map(canonical).join(',')}]`;
  if (value && typeof value === 'object') return `{${Object.keys(value).sort().map(k => `${JSON.stringify(k)}:${canonical(value[k])}`).join(',')}}`;
  return JSON.stringify(value);
}
export const hash = (value: any) => createHash('sha256').update(canonical(value)).digest('hex');

const MODULE_ALIASES: Record<string, string> = {
  rdo: 'diario',
  almoxarifado: 'estoque',
  recursos_humanos: 'rh',
  qualidade: 'validacao',
};

export const moduleName = (value: string): string => {
  const normalized = String(value).trim().toLowerCase();
  return MODULE_ALIASES[normalized] || normalized;
};

export const CONSTRUTORA_MODULES = [
  'lotes',
  'diario',
  'validacao',
  'rh',
  'epi',
  'estoque',
  'fornecedores',
  'compras',
  'adm',
  'custos_360',
  'financeiro',
  'investidores',
] as const;

export const OBRA_MODULES = [
  'lotes',
  'diario',
  'validacao',
  'rh',
  'epi',
  'estoque',
  'compras',
  'adm',
  'custos_360',
] as const;

export function validateModules(raw: unknown, scope: 'construtora' | 'obra'): string[] {
  if (!Array.isArray(raw)) throw new Error('Módulos inválidos');
  const allowed: readonly string[] = scope === 'obra' ? OBRA_MODULES : CONSTRUTORA_MODULES;
  const out: string[] = [];
  const seen = new Set<string>();
  for (const item of raw) {
    if (typeof item !== 'string') throw new Error('Módulos inválidos');
    const normalized = moduleName(item);
    if (!allowed.includes(normalized)) throw new Error('Módulos inválidos');
    if (!seen.has(normalized)) {
      seen.add(normalized);
      out.push(normalized);
    }
  }
  return out;
}

export function active(data: any): boolean { return data?.isActive === true; }
export function manager(data: any): boolean { return active(data) && (data.isAdmin === true || data.isOwner === true || data.role === 'admin' || data.role === 'owner'); }

export function hasModuleAccess(
  auth: {dev: boolean; cm?: any; om?: any},
  module: string,
  hasObraScope: boolean,
): boolean {
  if (auth.dev || manager(auth.cm)) return true;
  if (!active(auth.cm)) return false;
  const target = moduleName(module);
  const cmModules = Array.isArray(auth.cm?.modules) ? auth.cm.modules.map(moduleName) : [];
  if (!hasObraScope) {
    if (target === 'investidores' && auth.cm?.role === 'gestor') return true;
    return cmModules.includes(target);
  }
  if (!active(auth.om)) return false;
  if (manager(auth.om)) return true;
  const omModules = Array.isArray(auth.om?.modules) ? auth.om.modules.map(moduleName) : [];
  return omModules.includes(target) || cmModules.includes(target);
}
