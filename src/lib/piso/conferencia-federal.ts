import { urlDouValida } from "./dou";
export const BLOQUEIO_FINANCEIRO_PISO = "Situação federal excepcional: aguarde a validação financeira da ACO. Nenhuma nova execução está autorizada.";
export const camposFederais = ["valor_homologado","desconto_saldo","acerto_contas","valor_transferido"] as const;
export const camposPublicacao = ["portaria_gm_numero","portaria_gm_data_ato","portaria_gm_data_publicacao","portaria_gm_url_dou","portaria_gm_edicao","portaria_gm_secao","portaria_gm_pagina"] as const;
export function travaExcepcionalPiso(c: any): boolean { return c?.portaria_conferencia?.bloqueio_financeiro === true; }
export function pdfsPortariaPiso(arquivos: any[] = []) {
  return arquivos.filter(a => a.categoria === "portaria_gm" && a.id && /^[a-f0-9]{64}$/i.test(a.sha256 ?? ""))
    .sort((a,b) => String(b.enviado_em ?? "").localeCompare(String(a.enviado_em ?? "")) || String(b.id).localeCompare(String(a.id)));
}
export function conferenciaVigentePiso(c: any, arquivos: any[] = []): boolean {
  const v = c?.portaria_conferencia;
  const pdf = pdfsPortariaPiso(arquivos)[0];
  return c?.tipo_parcela !== "decimo_terceiro" && ["localizado","nao_relacionado"].includes(v?.situacao) && Boolean(v.conferido_por && v.conferido_em && pdf &&
    pdf.id === v.arquivo_id && pdf.sha256 === v.sha256 &&
    c.portaria_gm_numero?.trim() && c.portaria_gm_data_ato && c.portaria_gm_data_publicacao &&
    urlDouValida(c.portaria_gm_url_dou) &&
    camposPublicacao.every(k => (c[k] ?? null) === (v.publicacao?.[k] ?? null)) &&
    (v.situacao === "localizado" ? camposFederais.every(k => c[k] != null) : v.bloqueio_financeiro === true && camposFederais.every(k => c[k] == null)));
}
export function ausenciaConferidaPiso(c: any, arquivos: any[] = []): boolean {
  return c?.portaria_conferencia?.situacao === "nao_relacionado" && conferenciaVigentePiso(c,arquivos);
}
