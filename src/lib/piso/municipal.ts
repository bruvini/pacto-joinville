import { brl } from "@/lib/format";
import { periodoAfcDocumentoPiso, type TipoParcelaPiso } from "./parcelas";

export type LinhaAnexoMunicipal = {
  cnes: string;
  nome: string;
  total: number;
};

export type DestinatarioMunicipal = {
  nome?: string | null;
  cargo?: string | null;
  unidade?: string | null;
};

export type DadosModeloMunicipal = {
  competencia: string;
  tipo_parcela?: TipoParcelaPiso;
  exercicio_referencia?: number;
  minutaSei?: string | null;
  minutaData?: string | null;
  memorandoSei?: string | null;
  memorandoData?: string | null;
  autoridade?: string | null;
  cargo?: string | null;
  portariaFederal?: string | null;
  portariaFederalData?: string | null;
  consultaInvestsus?: string | null;
  valorHomologado?: number | null;
  valorTransferido?: number | null;
  descontoSaldo?: number | null;
  descontoIdentificacao?: string | null;
  acertoContas?: number | null;
  acertoIdentificacao?: string | null;
  totalPublicado?: number | null;
  ausenciaFederalConferida?: boolean;
  situacaoFederalExcepcional?: boolean;
  federalLocalizado?: boolean;
  disponibilidade?: import('./conferencia-federal').SituacaoDisponibilidadePiso | null;
  linhas: LinhaAnexoMunicipal[];
  destinatarios?: DestinatarioMunicipal[];
};

export function anoCompetencia(competencia: string): string {
  return competencia.split("/")[1] || new Date().getFullYear().toString();
}

export function competenciaExtenso(competencia: string): string {
  const [mes, ano] = competencia.split("/").map(Number);
  if (!mes || !ano) return competencia || "[COMPETÊNCIA]";
  return new Date(ano, mes - 1, 1, 12).toLocaleDateString("pt-BR", {
    month: "long",
    year: "numeric",
  });
}

export function dataExtensoMunicipal(iso?: string | null): string {
  if (!iso) return "";
  return new Date(`${iso.slice(0, 10)}T12:00:00`).toLocaleDateString("pt-BR", {
    day: "2-digit",
    month: "long",
    year: "numeric",
  });
}

export function dataBrMunicipal(iso?: string | null): string {
  if (!iso) return "";
  return new Date(`${iso.slice(0, 10)}T12:00:00`).toLocaleDateString("pt-BR");
}

export function numeroSeiComAno(numero: string | null | undefined, competencia: string): string {
  const valor = String(numero ?? "").trim();
  if (!valor) return "[SEI]";
  return /\/20\d{2}\b/.test(valor) ? valor : `${valor}/${anoCompetencia(competencia)}`;
}

export function rotuloPortariaFederal(numero?: string | null): string {
  const valor = String(numero ?? "").trim();
  if (!valor) return "[PORTARIA GM/MS]";
  if (/portaria/i.test(valor)) return valor;
  if (/gm\/?ms/i.test(valor)) return `Portaria ${valor}`;
  return `Portaria GM/MS nº ${valor}`;
}

export function textoDisponibilidadeMunicipal(d:DadosModeloMunicipal):string {
 if(d.disponibilidade==="saldo_confirmado")return "Conforme informação recebida da área financeira, há recursos suficientes para a competência, observada a regular instrução orçamentária e financeira e os demais requisitos aplicáveis. O registro não constitui autorização de pagamento.";
 if(d.disponibilidade==="sem_saldo")return "Não há disponibilidade financeira suficiente informada para a competência. A execução financeira fica condicionada à confirmação posterior de recursos e aos demais requisitos aplicáveis.";
 return "A disponibilidade financeira encontra-se em apuração junto à área competente. A execução fica condicionada à confirmação de recursos e aos demais requisitos aplicáveis.";
}
export function notaFederalMunicipal(d: DadosModeloMunicipal): string {
  const portaria = rotuloPortariaFederal(d.portariaFederal);
  const dataPortaria = dataExtensoMunicipal(d.portariaFederalData) || "[DATA DA PORTARIA GM/MS]";
  const consulta = dataBrMunicipal(d.consultaInvestsus) || "[DATA DA CONSULTA]";
  if (d.ausenciaFederalConferida) return `*Os valores do Anexo I correspondem à apuração no InvestSUS (consulta em ${consulta}). O Município de Joinville não está relacionado no anexo da ${portaria}, de ${dataPortaria}. Não há valores federais individualizados nessa publicação para o município. A presente apuração não constitui homologação federal, confirmação de crédito ou autorização de pagamento. ${textoDisponibilidadeMunicipal(d)}`;
  let texto = d.tipo_parcela === "decimo_terceiro"
    ? `*Os valores referentes à 13ª parcela foram apurados na memória interna
por CNES, construída com as competências mensais homologadas do exercício,
e conciliados com a ${portaria}, de ${dataPortaria}. A memória de cálculo,
o histórico de origem e a confirmação ficam registrados no sistema
e devem ser juntados ao processo SEI como memória de conferência. Não houve nova transmissão
de Planilhas de Carga ao InvestSUS para esta parcela.`
    : `*Os valores foram estabelecidos com base na ${portaria}, de ${dataPortaria}, e na planilha disponibilizada no sistema InvestSUS (consulta em ${consulta}).`;

  const detalhes: string[] = [];
  const desconto = Math.abs(Number(d.descontoSaldo ?? 0));
  const acerto = Number(d.acertoContas ?? 0);

  if (desconto > 0.005) {
    const identificacao = String(d.descontoIdentificacao ?? "").trim();
    detalhes.push(
      `A referida Portaria registra valor homologado de ${brl(d.valorHomologado)} e valor transferido de ${brl(d.valorTransferido)}, com desconto de saldo em conta de ${brl(desconto)}.` +
      (identificacao ? ` Identificação do saldo: ${identificacao}.` : ""),
    );
  }
  if (Math.abs(acerto) > 0.005) {
    detalhes.push(
      `Foi considerado acerto de contas de ${brl(acerto)}. Identificação do acerto: ${String(d.acertoIdentificacao || "[IDENTIFICAR O ACERTO DE CONTAS]").trim()}.`,
    );
  }
  if (detalhes.length) texto += `\n\n${detalhes.join(" ")}`;
  if(d.situacaoFederalExcepcional&&d.federalLocalizado)texto+=`\n\n${textoDisponibilidadeMunicipal(d)}`;
  return texto;
}

export function gerarMinutaMunicipal(d: DadosModeloMunicipal): string {
  const competencia = d.tipo_parcela === "decimo_terceiro"
    ? periodoAfcDocumentoPiso(d) : competenciaExtenso(d.competencia);
  const naturezaParcela = d.tipo_parcela === "decimo_terceiro"
    ? competencia : `parcela mensal de ${competencia}`;
  const autoridade = String(d.autoridade || "[AUTORIDADE]");
  const cargo = String(d.cargo || "Secretária da Saúde");
  const portaria = rotuloPortariaFederal(d.portariaFederal);
  const dataPortaria = dataExtensoMunicipal(d.portariaFederalData) || "[DATA DA PORTARIA GM/MS]";
  const linhas = d.linhas
    .map((x) => `${x.cnes}\t${x.nome}\t${brl(x.total)}`)
    .join("\n");
  if (d.situacaoFederalExcepcional && !d.ausenciaFederalConferida && !d.federalLocalizado)
    return "Conferência da publicação federal pendente. Reconferir os documentos antes de elaborar a minuta.";
  if (d.ausenciaFederalConferida) return `Dispõe sobre a relação de estabelecimentos e os valores apurados no InvestSUS para fins de instrução da assistência financeira complementar destinada ao cumprimento do piso salarial nacional de enfermeiros, técnicos e auxiliares de enfermagem e parteiras, referente à ${naturezaParcela}.

A ${cargo}, ${autoridade}, em conformidade com a Lei Municipal nº 9.868 de 15 de julho de 2025, e tendo em vista o Título IX-A da Portaria de Consolidação GM/MS nº 6/2017 e a Portaria nº 307/2023/SES,

RESOLVE:

Art. 1º Divulgar a relação dos estabelecimentos e os respectivos valores apurados no InvestSUS, para fins de instrução administrativa, conforme Anexo I.

Art. 2º Os valores de que trata esta Portaria referem-se à ${naturezaParcela}. O Município de Joinville não está relacionado no anexo da ${portaria}, de ${dataPortaria}, que não apresenta valores individualizados para este ente na referida competência.

§1º A apuração apresentada no Anexo I não constitui homologação federal, confirmação de novo repasse ou autorização de pagamento.

§2º ${textoDisponibilidadeMunicipal(d)}

Art. 3º Esta Portaria entra em vigor na data de sua publicação.

${autoridade}
${cargo}

ANEXO I
CNES\tNOME\tVALOR APURADO — ${competencia.toUpperCase()}
${linhas}
TOTAL\t\t${d.totalPublicado == null ? "Não informado" : brl(d.totalPublicado)}

${notaFederalMunicipal(d)}`;

  const origemValores = d.tipo_parcela === "decimo_terceiro"
    ? "conforme memória interna por CNES conciliada com a Portaria GM/MS específica"
    : "conforme relatório e cálculo do Ministério da Saúde";

  // O SEI fornece cabeçalho e data automaticamente.
  return `Dispõe sobre a relação de estabelecimentos elegíveis para o recebimento da assistência financeira complementar destinada ao cumprimento do piso salarial nacional de enfermeiros, técnicos e auxiliares de enfermagem e parteiras, e os respectivos valores destinados a cada um, ${origemValores}, referente à ${naturezaParcela}.

A ${cargo}, ${autoridade}, em conformidade com a Lei Municipal nº 9.868 de 15 de julho de 2025, e tendo em vista o Título IX-A da Portaria de Consolidação GM/MS nº 6/2017, a ${portaria}, de ${dataPortaria} e a Portaria nº 307/2023/SES,

RESOLVE:

Art. 1º Divulgar a relação de estabelecimentos elegíveis para o recebimento da assistência financeira complementar destinada ao cumprimento do piso salarial nacional de enfermeiros, técnicos e auxiliares de enfermagem e parteiras, e os respectivos valores destinados a cada um, ${origemValores}.

§1º Para os fins desta Portaria, consideram-se estabelecimentos elegíveis aqueles que atendem os requisitos estabelecidos no Título IX-A da Portaria de Consolidação GM/MS nº 6/2017 e na Portaria nº 307/2023/SES.

§2º A relação dos estabelecimentos considerados elegíveis consta no Anexo I desta Portaria.

Art. 2º A assistência financeira de que trata esta Portaria refere-se à ${naturezaParcela}, conforme ${portaria}, de ${dataPortaria}.${d.situacaoFederalExcepcional&&d.federalLocalizado ? `\n\nParágrafo único. ${textoDisponibilidadeMunicipal(d)}` : ""}

Art. 3º Esta Portaria entra em vigor na data de sua publicação.

${autoridade}
${cargo}

ANEXO I
CNES\tNOME\t${competencia.toUpperCase()}
${linhas}
TOTAL\t\t${brl(d.totalPublicado)}

${notaFederalMunicipal(d)}`;
}

export function gerarMemorandoMunicipal(d: DadosModeloMunicipal): string {
  const minuta = numeroSeiComAno(d.minutaSei, d.competencia);
  const referencia = periodoAfcDocumentoPiso(d);
  // O cabeçalho e a data são inseridos pelo SEI. O endereçamento,
  // porém, faz parte do corpo do memorando e deve ser preservado.
  const destinatarios = (d.destinatarios ?? []).filter((dest) =>
    Boolean(dest.unidade?.trim() || dest.nome?.trim() || dest.cargo?.trim()),
  );
  const enderecamento = destinatarios.length
    ? destinatarios.map((dest, indice) => {
        const unidade = dest.unidade?.trim() || "[UNIDADE SEI]";
        const nome = dest.nome?.trim() || "[DESTINATÁRIO]";
        const cargo = dest.cargo?.trim() || "[CARGO]";
        // Preserva o padrão do memorando de referência: "À SES.UAP e",
        // seguido da segunda unidade em bloco separado.
        const conexao = destinatarios.length > 1 &&
          (indice === 0 && destinatarios.length === 2 ||
            indice === destinatarios.length - 2 && destinatarios.length > 2) ? " e" :
          indice < destinatarios.length - 2 ? "," : "";
        return `${indice === 0 ? "À " : ""}${unidade}${conexao}\n${nome}\n${cargo}`;
      }).join("\n\n")
    : "[DESTINATÁRIOS]";

  if (d.situacaoFederalExcepcional && !d.ausenciaFederalConferida && !d.federalLocalizado)
    return "Conferência da publicação federal pendente. Reconferir os documentos antes de elaborar o memorando.";
  return `${enderecamento}

Assunto: Publicação de Portaria${d.tipo_parcela === "decimo_terceiro" ? ` sobre ${referencia}` : ""} - Minuta SEI Nº ${minuta} - SES.UCP.ACP.

Prezadas(os),

Conforme estabelecido na Portaria Nº 307/2023/SES, solicita-se a elaboração e publicação de portaria conforme minuta em epígrafe.

Atenciosamente,`;
}
