import { useState } from "react";
import { Button } from "@/components/ui/button";
import { ausenciaConferidaPiso, conferenciaVigentePiso, camposFederais, pdfsPortariaPiso, travaExcepcionalPiso } from "@/lib/piso/conferencia-federal";
export function ConferenciaFederalPiso({c, arquivos, canEdit, saveComp}: {
  c:any; arquivos:any[]; canEdit:boolean; saveComp:(campo:string,valor:any)=>Promise<boolean>;
}) {
  const [situacao,setSituacao]=useState<string>("pendente");
  const [confirmo,setConfirmo]=useState(false);
  const [salvando,setSalvando]=useState(false);
  const pdf=pdfsPortariaPiso(arquivos)[0];
  const vigente=ausenciaConferidaPiso(c,arquivos);
  const atual=c.portaria_conferencia?.situacao;
  const rotulo=vigente?"Município não relacionado — conferência registrada":atual==="localizado" && conferenciaVigentePiso(c,arquivos)?"Município localizado no anexo":"Conferência pendente";
  return <section className="space-y-2 rounded-lg border p-3">
    <h4 className="text-sm font-semibold">Situação de Joinville na publicação</h4>
    <p className="text-xs text-muted-foreground">{rotulo}</p>
    {travaExcepcionalPiso(c) && <p className="rounded bg-amber-500/10 p-2 text-xs">Disponibilidade financeira em análise. Registro documental não autoriza empenho, liquidação ou pagamento. Valores federais desconhecidos permanecem não informados.</p>}
    {canEdit && <><label className="block text-xs">Registrar nova conferência
      <select className="mt-1 block w-full rounded border bg-background p-2" value={situacao} onChange={e=>{setSituacao(e.target.value);setConfirmo(false);}}>
        <option value="pendente">Conferência da publicação pendente</option>
        <option value="localizado">Município localizado no anexo</option>
        <option value="nao_relacionado">Município não relacionado no anexo</option>
      </select></label>
      {situacao!=="pendente" && <><p className="text-xs">PDF mais recente: {pdf?.nome_original ?? "Anexe o PDF da publicação."}</p>
      <label className="flex items-start gap-2 text-xs"><input type="checkbox" checked={confirmo} onChange={e=>setConfirmo(e.target.checked)} />Confirmo que conferi a publicação e seus anexos e a situação selecionada.</label></>}
      {situacao==="nao_relacionado" && camposFederais.some(k=>c[k]!=null) && <p className="text-xs text-destructive">Existem valores federais registrados. Confira a publicação e regularize os campos antes de confirmar ausência; não serão apagados automaticamente.</p>}
      <Button type="button" size="sm" variant="outline" disabled={salvando || (situacao!=="pendente" && (!confirmo || !pdf)) || (situacao==="nao_relacionado" && camposFederais.some(k=>c[k]!=null)) || (situacao==="localizado" && camposFederais.some(k=>c[k]==null))}
        onClick={async()=>{setSalvando(true);try{if(await saveComp("portaria_conferencia",{situacao,arquivo_id:situacao==="pendente"?null:pdf?.id}))setConfirmo(false);}finally{setSalvando(false);}}}>Registrar conferência</Button>
    </>}
    {vigente && <p className="text-xs text-muted-foreground">Confirmação registrada em {new Date(c.portaria_conferencia.conferido_em).toLocaleString("pt-BR")} · PDF vinculado ao hash SHA-256.</p>}
  </section>;
}
