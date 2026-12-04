export const contaAfcCanonica = (s:string) => /^[0-9]{3}\/(0|[1-9][0-9]{0,7})\/(0|[1-9][0-9]{0,19})-[0-9X]$/.test(s);
export type InstituicaoAfc = {id:string; valor_devido:number|null; sem_elegiveis?:boolean};
const centavos=(v:number)=>Math.round(v*100);
export function validarDistribuicaoAfc(parts:InstituicaoAfc[], valores:Record<string,string>, proposto:number|null|undefined) {
 const elegiveis=parts.filter(p=>!p.sem_elegiveis);
 if (proposto==null || !Number.isFinite(proposto)||proposto<=0||!elegiveis.length) return null;
 const ids=new Set(elegiveis.map(p=>p.id));
 if(ids.size!==elegiveis.length || Object.keys(valores).length!==ids.size || Object.keys(valores).some(id=>!ids.has(id)))return null;
 let soma=0;const distribuicao:Record<string,number>={};
 for(const p of elegiveis){
  const raw=valores[p.id]??"";
  if(!/^[0-9]{1,12}(\.[0-9]{1,2})?$/.test(raw)||p.valor_devido==null||!Number.isFinite(Number(p.valor_devido)))return null;
  const v=Number(raw);if(centavos(v)>centavos(Number(p.valor_devido)))return null;
  soma+=centavos(v);distribuicao[p.id]=v;
 }
 return soma===centavos(proposto)?distribuicao:null;
}
