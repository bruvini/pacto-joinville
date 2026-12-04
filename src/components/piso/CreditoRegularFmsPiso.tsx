import { CheckCircle2 } from "lucide-react";
import { CampoBlur } from "./campos";
import { SeiButton } from "@/components/inputs/SeiLink";
import { linkValido } from "@/lib/sei";
import { brl } from "@/lib/format";
import { dentroTolerancia, numeroSeiCreditoPiso } from "@/lib/piso/regras";

export function CreditoRegularFmsPiso({c,dis,saveComp}:{c:any;dis:boolean;saveComp:(campo:string,valor:any)=>Promise<boolean>}) {
 return (
      <section className="space-y-4 rounded-lg border p-4">
        <div>
          <h3 className="text-sm font-semibold">Confirmação do recurso no FMS</h3>
          <p className="text-xs text-muted-foreground">Registre a Informação SEI do crédito efetivo, independentemente da data da publicação municipal.</p>
        </div>
        <div className="grid gap-2 sm:grid-cols-2">
          <CampoBlur
            label="Data do crédito no FMS"
            type="date"
            value={c.credito_fms_data}
            disabled={dis}
            onSave={(v) => saveComp("credito_fms_data", v)}
          />
          <CampoBlur
            label="Valor creditado no FMS"
            type="moeda"
            value={c.credito_fms_valor}
            disabled={dis}
            invalid={
              c.credito_fms_valor != null && c.valor_transferido != null &&
              !dentroTolerancia(c.credito_fms_valor, c.valor_transferido)
            }
            onSave={(v) => saveComp("credito_fms_valor", v)}
          />
        </div>
        <div className="grid items-start gap-2 sm:grid-cols-[1.2fr_0.7fr_1.5fr_auto]">
          <CampoBlur
            label="Informação SEI"
            value={c.credito_fms_referencia}
            disabled={dis}
            onSave={(v) => saveComp("credito_fms_referencia", v)}
          />
          <CampoBlur
            label="Número SEI"
            value={numeroSeiCreditoPiso(c)}
            disabled={dis}
            onSave={(v) => saveComp("credito_fms_numero_sei", v)}
          />
          <CampoBlur
            label="Link da Informação no SEI"
            value={c.credito_fms_link}
            disabled={dis}
            invalid={Boolean(c.credito_fms_link && !linkValido(c.credito_fms_link))}
            onSave={(v) => saveComp("credito_fms_link", v)}
          />
          {linkValido(c.credito_fms_link) && (
            <div className="self-end">
              <SeiButton href={c.credito_fms_link} label="Abrir no SEI" />
            </div>
          )}
        </div>
        {c.credito_fms_valor != null && c.valor_transferido != null &&
          !dentroTolerancia(c.credito_fms_valor, c.valor_transferido) && (
            <CampoBlur
              multiline
              label="Justificativa documental da diferença"
              value={c.justificativa_credito}
              disabled={dis}
              onSave={(v) => saveComp("justificativa_credito", v)}
            />
          )}
        <div className="grid gap-2 sm:grid-cols-2 xl:grid-cols-4">
          {[
            ["Homologado pela União", c.valor_homologado],
            ["Compensação federal", c.desconto_saldo],
            ["Transferência prevista", c.valor_transferido],
            ["Crédito registrado", c.credito_fms_valor],
          ].map(([label, valor]) => (
            <div key={String(label)} className="rounded-md border bg-muted/15 p-3">
              <span className="text-xs text-muted-foreground">{label}</span>
              <b className="block tabular-nums">{valor == null ? "Não informado" : brl(Number(valor))}</b>
            </div>
          ))}
        </div>
        {c.credito_fms_valor != null && c.valor_transferido != null &&
          dentroTolerancia(c.credito_fms_valor, c.valor_transferido) && (
            <p className="flex items-center gap-2 text-xs text-success">
              <CheckCircle2 className="h-4 w-4" /> Crédito compatível com a transferência prevista.
            </p>
          )}
        <p className="text-xs text-muted-foreground">O crédito registrado não comprova o saldo bancário disponível. Eventual necessidade de complemento deve ser tratada na etapa de empenho com a área financeira.</p>
      </section>

 );
}
