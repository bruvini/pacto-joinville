/** Prévia de saldos. PostgreSQL mantém a autoridade transacional. */
export type ProtecaoCompetencia={reserva:number;compromisso:number};
const cent=(n:number)=>Math.round(n*100);
export function apurarProtecaoNe(liquida:number,competencias:ProtecaoCompetencia[],legado=0){
 const protegido=Math.max(cent(legado),competencias.reduce((s,x)=>s+Math.max(cent(x.reserva),cent(x.compromisso)),0));
 const comprometido=competencias.reduce((s,x)=>s+cent(x.compromisso),0);
 return {protegido:protegido/100,livre:(cent(liquida)-protegido)/100,
  reservasNaoConsumidas:competencias.reduce((s,x)=>s+Math.max(0,cent(x.reserva)-cent(x.compromisso)),0)/100,
  comprometido:comprometido/100};
}
export function faseIAtiva(ne:unknown):boolean{
 return typeof ne==="object"&&ne!==null&&"fase_i_ativa" in ne&&ne.fase_i_ativa===true;
}
/** Reserva existente continua sendo teto da competência. Sem reserva, saldo global livre.
 * Antes da ativação SQL, manter exatamente a regra anterior (falhar fechado). */
export function saldoSolicitavel(args:{faseI:boolean;saldoGlobal:number|null|undefined;saldoReserva:number|null|undefined;reservaAtiva:boolean}):number|null{
 if(args.reservaAtiva) return args.saldoReserva==null?null:Math.max(0,cent(args.saldoReserva)/100);
 if(!args.faseI||args.saldoGlobal==null||!Number.isFinite(args.saldoGlobal))return null;
 return Math.max(0,cent(args.saldoGlobal)/100);
}
