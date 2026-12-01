import {useId,type ComponentProps,type ReactNode,type FocusEventHandler} from "react";
import {CheckCircle2,LockKeyhole,X} from "lucide-react";
import {Input} from "@/components/ui/input";
import {Label} from "@/components/ui/label";
import {Badge} from "@/components/ui/badge";
import {SeiLink} from "@/components/inputs/SeiLink";

/** Apresentação exclusivamente controlada pelo módulo: sem queries, gravações ou regras de negócio. */
export function CampoNumeroSei({rotulo="Número SEI",...props}:ComponentProps<typeof Input>&{rotulo?:string}){
 const id=useId();
 return <div className="min-w-0 space-y-1">
  <Label htmlFor={props.id??id} className="text-xs">{rotulo}</Label>
  <Input {...props} id={props.id??id}/>
 </div>;
}
export function CampoLinkSei({rotulo="Link SEI",onBlur,...props}:ComponentProps<typeof SeiLink>&{rotulo?:string;onBlur?:FocusEventHandler<HTMLDivElement>}){
 const id=useId();
 return <div className="min-w-0 space-y-1">
  <Label id={id} className="text-xs">{rotulo}</Label>
  <div role="group" aria-labelledby={id} onBlur={event=>{if(!event.currentTarget.contains(event.relatedTarget as Node|null))onBlur?.(event);}}><SeiLink {...props}/></div>
 </div>;
}
export function EstadoDocumentoFinanceiro({estado,rotulo}:{estado:"completo"|"pendente"|"bloqueado";rotulo?:string}){
 return <Badge variant={estado==="bloqueado"?"secondary":"outline"}
  className={estado==="completo"?"gap-1 bg-success text-success-foreground":"gap-1"}>
  {estado==="completo"?<CheckCircle2 className="h-3 w-3"/>:estado==="bloqueado"?<LockKeyhole className="h-3 w-3"/>:null}
  {rotulo??(estado==="completo"?"Concluída":estado==="bloqueado"?"Aguardando anterior":"Pendente")}
 </Badge>;
}
export function CabecalhoEtapaFinanceira({titulo,descricao,estado}:{titulo:ReactNode;descricao?:ReactNode;estado:ReactNode}){
 return <span className="flex min-w-0 flex-1 flex-wrap items-center justify-between gap-2 pr-3 text-left">
  <span className="min-w-0 flex-1">
   <span className="block text-sm font-semibold">{titulo}</span>
   {descricao&&<span className="mt-0.5 block text-[11px] font-normal text-muted-foreground">{descricao}</span>}
  </span>
  {estado}
 </span>;
}
export function MatrizFinanceira({estado,children,label="Matriz de assinaturas",className=""}:{estado:ReactNode;children:ReactNode;label?:string;className?:string}){
 return <div className={"space-y-3 rounded-lg border bg-muted/10 p-3 "+className} aria-label={label}>
  <div className="flex flex-wrap items-center gap-2">
   <h5 className="text-xs font-semibold uppercase tracking-wide text-muted-foreground">Matriz de assinaturas</h5>
   {estado}
  </div>
  {children}
 </div>;
}
export function LinhaRequisitoAssinatura({titulo,descricao,children}:{titulo:ReactNode;descricao:ReactNode;children:ReactNode}){
 return <div className="grid gap-2 md:grid-cols-[220px_minmax(0,1fr)] md:items-center">
  <div><p className="text-xs font-medium">{titulo}</p><p className="text-[11px] text-muted-foreground">{descricao}</p></div>
  <div className="min-w-0">{children}</div>
 </div>;
}
export function AssinaturaConferidaFinanceira({nome,cargo,evidencia,onRetirar,retirando=false}:{nome:string;cargo:ReactNode;evidencia?:ReactNode;onRetirar?:()=>void;retirando?:boolean}){
 return <div className="flex flex-wrap items-center gap-2 rounded-md border bg-background px-2.5 py-2">
  <CheckCircle2 className="h-4 w-4 shrink-0 text-success"/>
  <div className="min-w-0 flex-1">
   <p className="break-words text-xs font-medium">{nome}</p>
   <p className="break-words text-[11px] text-muted-foreground">{cargo}</p>
  </div>
  {evidencia}
  {onRetirar&&<button type="button" aria-label={"Retirar assinatura de "+nome} title="Retirar assinatura"
   disabled={retirando} onClick={onRetirar} className="text-muted-foreground hover:text-destructive disabled:opacity-50"><X className="h-3.5 w-3.5"/></button>}
 </div>;
}
export function SecaoPagamentoFinanceiro({tipo,children,icone}:{tipo:"programacao"|"comprovante";children:ReactNode;icone?:ReactNode}){
 return <section className="space-y-2 rounded-md border p-3">
  <h6 className="flex items-center gap-2 text-xs font-semibold">{icone}{tipo==="programacao"?"1. Programação de pagamento":"2. Comprovante de Pagamento"}</h6>
  {children}
 </section>;
}
