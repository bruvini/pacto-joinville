import { describe, it, expect } from "vitest";
import {
  urlDouValida,
  iguaisCentavo,
  soma,
  pendenciasEtapa,
  docCompleto,
  encaminhado,
  transferenciaFederalEsperada,
} from "./regras";
import {
  auditarPlanilha,
  auditarPlanilhaCarga,
  cpfValido,
  lerPlanilhaComCabecalho,
  numeroPlanilha,
} from "./planilha";

const base = {
  comp: { etapas_concluidas: {} },
  parts: [],
  obrigs: [],
  docs: [],
  assinaturas: [],
  matriz: [],
  encaminhamentos: [],
  cnes: [],
} as any;

describe("regras piso", () => {
  it("valida URL do DOU", () => {
    expect(urlDouValida("https://www.in.gov.br/web/dou/-/portaria-1")).toBe(true);
    expect(urlDouValida("http://www.in.gov.br/web/dou/x")).toBe(false);
    expect(urlDouValida("https://in.gov.br.evil.com/web/dou/x")).toBe(false);
    expect(urlDouValida("https://www.in.gov.br/outra")).toBe(false);
  });
  it("concilia centavo a centavo", () => {
    expect(iguaisCentavo(0.1 + 0.2, 0.3)).toBe(true);
    expect(iguaisCentavo(10, 10.01)).toBe(false);
    expect(soma([0.1, 0.2, null])).toBe(0.3);
  });
  it("calcula a transferência federal sem permitir saldo negativo antes do acerto", () => {
    expect(transferenciaFederalEsperada(100000, 120000, 35000)).toBe(35000);
    expect(transferenciaFederalEsperada(100000, 20000, 5000)).toBe(85000);
  });
  it("13ª exige Portaria e cálculo conferido por CNES na primeira etapa", () => {
    const comp = { tipo_parcela: "decimo_terceiro",
      valor_homologado: 100, valor_transferido: 100,
      investsus_resumo: { origem_calculo: "afc13_cnes", por_cnes: { "1234567": 100 } },
      valor_apurado_investsus: 100,
    };
    const pendencias = pendenciasEtapa(2, { ...base, comp, arquivos: [] });
    expect(pendencias).toContain("Importe o PDF da Portaria GM/MS específica da 13ª.");
    expect(pendencias).toContain("Confirme a memória da 13ª calculada com as competências mensais e conciliada à Portaria.");
    expect(pendencias).not.toContain("Informe a data da consulta ao InvestSUS.");
  });

  it("13ª libera a primeira etapa somente com valores CNES calculados e Portaria conferida", () => {
    const comp = {
      tipo_parcela: "decimo_terceiro",
      portaria_gm_numero: "8.964/2025",
      portaria_gm_data_publicacao: "2025-11-26",
      portaria_gm_url_dou: "https://www.in.gov.br/web/dou/-/portaria-gm-8964",
      valor_homologado: 125, valor_transferido: 125,
      valor_apurado_investsus: 125,
      investsus_resumo: {
        origem_calculo: "simulacao13_conferida",
        por_cnes: { "1234567": 75, "7654321": 50 },
      },
    };
    const ctx = { ...base, comp,
      parts: [{ id: "instituicao", prestador_id: "p", prestadores: { nome_instituicao: "Hospital" } }],
      cnes: [{ prestador_id: "p", cnes: "1234567" }, { prestador_id: "p", cnes: "7654321" }],
      arquivos: [{ categoria: "portaria_gm" }],
    };
    expect(pendenciasEtapa(2, ctx)).toEqual([]);
    expect(pendenciasEtapa(2, { ...ctx, comp: { ...comp, valor_homologado: 124 } }))
      .toContain("O valor por CNES calculado difere do valor homologado na Portaria Federal.");
    expect(pendenciasEtapa(3, ctx)).not.toContain(
      "Importe o PDF da Portaria GM/MS específica da 13ª.",
    );
  });

  it("exige data de consulta ao InvestSUS na etapa 2, não na etapa 3", () => {
    const comp = {
      portaria_gm_numero: "12.295",
      portaria_gm_data_publicacao: "2026-11-04",
      portaria_gm_url_dou: "https://www.in.gov.br/web/dou/portaria",
      valor_homologado: 100,
      valor_apurado_investsus: 100,
      valor_transferido: 100,
    };
    const arquivos = [{ categoria: "investsus" }, { categoria: "portaria_gm" }];
    expect(pendenciasEtapa(2, { ...base, comp, arquivos }))
      .toContain("Informe a data da consulta ao InvestSUS.");
    expect(pendenciasEtapa(3, { ...base, comp, arquivos }))
      .not.toContain("Informe a data da consulta ao InvestSUS.");
    expect(pendenciasEtapa(2, { ...base,
      comp: { ...comp, municipal_config: { consulta_investsus: "2026-10-20" } }, arquivos }))
      .not.toContain("Consulta ao InvestSUS anterior à publicação federal.");
  });

  it("não bloqueia a etapa 2 por falta de identificação do saldo descontado", () => {
    const comp = {
      portaria_gm_numero: "12.295",
      portaria_gm_data_publicacao: "2026-11-04",
      portaria_gm_url_dou: "https://www.in.gov.br/web/dou/portaria",
      municipal_config: { consulta_investsus: "2026-10-20" },
      valor_homologado: 9876.68, valor_apurado_investsus: 9876.68,
      desconto_saldo: 8114.28, valor_transferido: 1762.4,
      desconto_identificacao: null,
      investsus_auditoria: { versao_regras: 5, interna: { erros: 0 },
        conciliacao: { criticas: 0 } },
    };
    const arquivos = [{ categoria: "investsus" }, { categoria: "portaria_gm" }];
    const pendencias = pendenciasEtapa(2, { ...base, comp, arquivos });
    expect(pendencias).not.toContain("Identifique o saldo descontado.");
    expect(pendencias).not.toContain("Consulta ao InvestSUS anterior à publicação federal.");
  });

  it("etapa 2 bloqueia críticas da conciliação sem continuidade excepcional", () => {
    const comp = {
      portaria_gm_numero: "1",
      municipal_config: { consulta_investsus: "2026-01-01" },
      portaria_gm_data_publicacao: "2026-01-01",
      portaria_gm_url_dou: "https://www.in.gov.br/web/dou/x",
      valor_homologado: 100,
      valor_apurado_investsus: 100,
      valor_transferido: 100,
      investsus_auditoria: { versao_regras: 5, conciliacao: { criticas: 1 } },
    };
    const arquivos = [{ categoria: "investsus" }, { categoria: "portaria_gm" }];
    expect(pendenciasEtapa(2, { ...base, comp, arquivos })).toContain(
      "A conciliação possui críticas bloqueantes; corrija ou registre continuidade excepcional.",
    );
    expect(
      pendenciasEtapa(2, {
        ...base,
        arquivos,
        comp: { ...comp, conciliacao_excecao_por: "u", justificativa_conciliacao: "Conferido" },
      }),
    ).toEqual([]);
  });
  it("etapa 2 também bloqueia erros da auditoria interna do InvestSUS", () => {
    const comp = {
      portaria_gm_numero: "1",
      municipal_config: { consulta_investsus: "2026-01-01" },
      portaria_gm_data_publicacao: "2026-01-01",
      portaria_gm_url_dou: "https://www.in.gov.br/web/dou/x",
      valor_homologado: 100,
      valor_apurado_investsus: 100,
      valor_transferido: 100,
      investsus_auditoria: { versao_regras: 5, interna: { erros: 1 }, conciliacao: { criticas: 0 } },
    };
    const arquivos = [{ categoria: "investsus" }, { categoria: "portaria_gm" }];
    expect(pendenciasEtapa(2, { ...base, comp, arquivos })).toContain(
      "A planilha do InvestSUS possui erros internos que precisam ser conferidos na origem.",
    );
    expect(
      pendenciasEtapa(2, {
        ...base,
        comp: {
          ...comp,
          conciliacao_excecao_por: "u",
          justificativa_conciliacao: "Justificativa da conciliação",
        },
        arquivos,
      }),
    ).toContain("A planilha do InvestSUS possui erros internos que precisam ser conferidos na origem.");
  });

  it("não usa contagens antigas como se fossem auditoria atual", () => {
    const comp = {
      portaria_gm_numero: "1",
      municipal_config: { consulta_investsus: "2026-01-01" },
      portaria_gm_data_publicacao: "2026-01-01",
      portaria_gm_url_dou: "https://www.in.gov.br/web/dou/x",
      valor_homologado: 100,
      valor_apurado_investsus: 100,
      valor_transferido: 100,
      investsus_auditoria: {
        interna: { erros: 24 },
        conciliacao: { criticas: 58 },
      },
    };
    const arquivos = [{ categoria: "investsus" }, { categoria: "portaria_gm" }];
    const pendencias = pendenciasEtapa(2, { ...base, comp, arquivos });
    expect(pendencias).toContain("Reprocesse a auditoria do InvestSUS com as regras atuais.");
    expect(pendencias).not.toContain(
      "A planilha do InvestSUS possui erros internos que precisam ser conferidos na origem.",
    );
    expect(pendencias).not.toContain(
      "A conciliação possui críticas bloqueantes; corrija ou registre continuidade excepcional.",
    );
  });

  it("não exige processo anual de empenho/liquidação na Etapa 5", () => {
    const parte = {
      id: "participante-1",
      prestador_id: "prestador-1",
      prestadores: { nome_instituicao: "Instituição" },
      sem_elegiveis: false,
    };
    const obrigacaoBase = {
      id: "obrigacao-1",
      participante_id: "participante-1",
      fonte: "1500",
      cr_dotacao: "CR 001",
    };
    const ctx = {
      ...base,
      parts: [parte],
      obrigs: [{ ...obrigacaoBase, processo_sei: null, link_processo_sei: null }],
    };
    const pendencias = pendenciasEtapa(5, ctx);
    // A Solicitação de NE e a Nota de Empenho continuam sendo obrigatórias;
    // somente a redundância do processo SEI anual foi retirada.
    expect(pendencias).toContain("Instituição: complete a Solicitação de Nota de Empenho");
    expect(pendencias.join(" ")).not.toMatch(/processo anual|link SEI válido para o processo anual/i);
    expect(pendencias.join(" ")).not.toMatch(/informe a fonte|informe a CR\/dotação/);

    const comProcesso = pendenciasEtapa(5, {
      ...ctx,
      obrigs: [{
        ...obrigacaoBase,
        processo_sei: "26.0.123456-0",
        link_processo_sei: "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=procedimento_trabalhar&id_procedimento=1",
      }],
    });
    expect(comProcesso).toEqual(pendencias);
  });

  it("Nota de Empenho só fica completa com número no formato número/ano", () => {
    const ctx = { matriz: [], assinaturas: [] };
    const baseDoc = {
      id: "ne",
      tipo: "nota_empenho",
      participante_id: null,
      obrigacao_id: "o",
      numero_sei: "31130338",
      link_sei: "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=documento_visualizar&id_documento=1",
      data_documento: "2026-10-02",
    };
    expect(docCompleto(ctx, { ...baseDoc, numero: null })).toBe(false);
    expect(docCompleto(ctx, { ...baseDoc, numero: "6715-2026" })).toBe(false);
    expect(docCompleto(ctx, { ...baseDoc, numero: "6715/2026" })).toBe(true);
  });

  it("qualquer documento operacional só fica completo com Nº SEI, link SEI válido e data", () => {
    const ctx = { matriz: [], assinaturas: [] };
    const baseDoc = {
      id: "p",
      tipo: "portaria_municipal",
      participante_id: null,
      obrigacao_id: null,
    };
    expect(
      docCompleto(ctx, {
        ...baseDoc,
        numero_sei: "31150000",
        link_sei: null,
        data_documento: "2026-10-02",
      }),
    ).toBe(false);
    expect(
      docCompleto(ctx, {
        ...baseDoc,
        numero_sei: "31150000",
        link_sei: "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=documento_visualizar&id_documento=1",
        data_documento: null,
      }),
    ).toBe(false);
    expect(
      docCompleto(ctx, {
        ...baseDoc,
        numero_sei: "31150000",
        link_sei: "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=documento_visualizar&id_documento=1",
        data_documento: "2026-10-02",
      }),
    ).toBe(true);
  });

  it("Aviso de Movimento - Subempenho exige Nº SEI, link SEI válido e data", () => {
    const ctx = { matriz: [], assinaturas: [] };
    const baseDoc = {
      id: "avs",
      tipo: "aviso_subempenho",
      participante_id: null,
      obrigacao_id: "o",
      numero: null,
    };
    expect(
      docCompleto(ctx, {
        ...baseDoc,
        numero_sei: "31140000",
        link_sei: null,
        data_documento: "2026-10-02",
      }),
    ).toBe(false);
    expect(
      docCompleto(ctx, {
        ...baseDoc,
        numero_sei: "31140000",
        link_sei: "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=documento_visualizar&id_documento=1",
        data_documento: null,
      }),
    ).toBe(false);
    expect(
      docCompleto(ctx, {
        ...baseDoc,
        numero_sei: "31140000",
        link_sei: "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=documento_visualizar&id_documento=1",
        data_documento: "2026-10-02",
      }),
    ).toBe(true);
  });

  it("documento completo exige assinaturas obrigatórias", () => {
    const doc = {
      id: "d",
      tipo: "minuta",
      participante_id: null,
      obrigacao_id: null,
      numero_sei: "1",
      link_sei: "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=documento_visualizar&id_documento=1",
      data_documento: "2026-10-02",
    };
    const matriz = [{ tipo_documento: "minuta", slot_key: "g", opcional: false }];
    expect(docCompleto({ matriz, assinaturas: [] }, doc)).toBe(false);
    expect(docCompleto({ matriz, assinaturas: [{ documento_id: "d", slot: "g" }] }, doc)).toBe(
      true,
    );
  });
  it("encaminhamento considera a última ação", () => {
    const e = [
      { documento_id: "d", acao: "encaminhado", ocorrido_em: "1" },
      { documento_id: "d", acao: "revertido", ocorrido_em: "2" },
    ];
    expect(encaminhado(e, "d")).toBe(false);
  });
  it("etapa 4 valida exclusivamente o crédito recebido no FMS", () => {
    const comp = {
      credito_fms_data: "2026-01-01",
      credito_fms_valor: 90,
      credito_fms_referencia: "Informação SEI Nº 31158661/2026 - SES.UFI.AFI",
      credito_fms_link: "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=procedimento_trabalhar&id_procedimento=1",
      valor_transferido: 100,
    };
    expect(pendenciasEtapa(4, { ...base, comp })).toContain(
      "Crédito difere do valor transferido; registre justificativa documental.",
    );
    expect(
      pendenciasEtapa(4, {
        ...base,
        comp: { ...comp, justificativa_credito: "Desconto bancário" },
      }),
    ).toEqual([]);
  });
});

describe("Etapa 7 do Piso — pagamento e programação documental", () => {
  const doc = (tipo: string, dataDocumento: string | null) => ({
    id: tipo, tipo, obrigacao_id: "ob-1", numero_sei: "12345678",
    link_sei: "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=documento_visualizar&id_documento=123",
    data_documento: dataDocumento,
  });
  const ctx = {
    ...base,
    parts: [{ id: "part-1", prestadores: { nome_instituicao: "Hospital" }, valor_devido: 120 }],
    obrigs: [{ id: "ob-1", participante_id: "part-1", data_programacao: null,
      data_pagamento: "2026-10-08", valor_pago: 120 }],
    docs: [doc("programacao_pagamento", "2026-10-15"),
      doc("comprovante_pagamento", "2026-10-09")],
  };
  it("libera o pagamento anterior à data do documento de programação, sem data duplicada na obrigação", () => {
    expect(pendenciasEtapa(7, ctx)).toEqual([]);
  });
  it("mantém a data do documento da programação obrigatória", () => {
    const docs = [doc("programacao_pagamento", null), doc("comprovante_pagamento", "2026-10-09")];
    expect(pendenciasEtapa(7, { ...ctx, docs }))
      .toContain("Hospital · NE #1: complete a Programação de pagamento (Nº SEI, link válido, data e assinaturas exigidas)");
  });
});

describe("notificação por e-mail do Piso", () => {
  const participante = {
    id: "participante-1",
    prestador_id: "prestador-1",
    sem_elegiveis: false,
    prestadores: { nome_instituicao: "Hospital Teste" },
  };
  const programacao = {
    obrigs: [{id:"ne-email", participante_id: participante.id}],
    docs: [{id:"doc-programacao", tipo:"programacao_pagamento", obrigacao_id:"ne-email", participante_id:null,
      numero_sei:"123",link_sei:"https://sei.joinville.sc.gov.br/",data_documento:"2026-10-09"}],
  };
  const contato = {
    id: "email-1",
    prestador_id: "prestador-1",
    email: "financeiro@hospital.org.br",
  };

  it("bloqueia a etapa sem destinatário e libera após envio + processo SEI", () => {
    expect(
      pendenciasEtapa(8, {
        ...base,
        ...programacao,
        parts: [participante],
        emailsPrestador: [contato],
        notificacoesEmail: [],
      }),
    ).toContain("Hospital Teste: selecione ao menos um destinatário para a notificação");

    expect(
      pendenciasEtapa(8, {
        ...base,
        ...programacao,
        parts: [participante],
        emailsPrestador: [contato],
        notificacoesEmail: [
          {
            participante_id: "participante-1",
            destinatarios: ["financeiro@hospital.org.br"],
            assunto: "Piso de Enfermagem - Outubro de 2026",
            corpo: "Mensagem",
            enviado_em: "2026-10-07T12:00:00.000Z",
            processo_sei_numero: "26.0.000001-0",
            processo_sei_link:
              "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=procedimento_trabalhar&id_procedimento=1",
          },
        ],
      }),
    ).toEqual([]);
  });

  it("exige relatório executivo posterior à última notificação antes do encerramento", () => {
    const notificacao = {
      participante_id: "participante-1",
      destinatarios: ["financeiro@hospital.org.br"],
      assunto: "Piso de Enfermagem - Outubro de 2026",
      corpo: "Mensagem",
      enviado_em: "2026-10-07T12:00:00.000Z",
      processo_sei_numero: "26.0.000001-0",
      processo_sei_link:
        "https://sei.joinville.sc.gov.br/sei/controlador.php?acao=procedimento_trabalhar&id_procedimento=1",
      updated_at: "2026-10-07T12:05:00.000Z",
    };
    const concluidas = Object.fromEntries(
      [1, 2, 3, 4, 5, 6, 7, 8].map((n) => [String(n), true]),
    );
    const ctx = {
      ...base,
      comp: {
        etapas_concluidas: concluidas,
        relatorio_gerado_em: "2026-10-07T12:00:00.000Z",
      },
      parts: [participante],
      emailsPrestador: [contato],
      notificacoesEmail: [notificacao],
    };

    expect(pendenciasEtapa(9, ctx)).toContain(
      "Gere novamente o Relatório Executivo após concluir as notificações por e-mail.",
    );
    expect(
      pendenciasEtapa(9, {
        ...ctx,
        comp: { ...ctx.comp, relatorio_gerado_em: "2026-10-07T12:10:00.000Z" },
      }),
    ).toEqual(["Etapa 1 possui pendências"]); // Relatório atualizado não dispensa evidências anteriores.
  });
});

describe("planilha de carga", () => {
  it("normaliza valores financeiros com separadores em ambos os padrões", () => {
    expect(numeroPlanilha("3.325,00")).toBe(3325);
    expect(numeroPlanilha("3,325.00")).toBe(3325);
    expect(numeroPlanilha("2.908,83")).toBe(2908.83);
    expect(numeroPlanilha("2,908.83")).toBe(2908.83);
    expect(numeroPlanilha(3325)).toBe(3325);
  });

  it("lê o valor bruto numérico do XLSX, sem transformar 3325 em 3,325", async () => {
    const XLSX = await import("xlsx");
    const ws = XLSX.utils.aoa_to_sheet([
      ["CPF PROFISSIONAL", "CNES EMPREGADOR", "CBO", "JORNADA SEMANAL (CARGA HORARIA)", "SALÁRIO BASE (MENSAL)"],
      ["52998224725", "1234567", "322205", 44, 3325],
    ]);
    ws["E2"].z = "#,##0.00";
    const wb = XLSX.utils.book_new();
    XLSX.utils.book_append_sheet(wb, ws, "PisoEnfermagem");
    const bytes = XLSX.write(wb, { type: "array", bookType: "xlsx" }) as ArrayBuffer;
    const rows = await lerPlanilhaComCabecalho(bytes);
    expect(rows[0]["SALÁRIO BASE (MENSAL)"]).toBe(3325);
  });

  it("valida CPF", () => {
    expect(cpfValido("529.982.247-25")).toBe(true);
    expect(cpfValido("111.111.111-11")).toBe(false);
    expect(cpfValido("998224725")).toBe(false);
  });
  it("audita linhas", () => {
    const r = auditarPlanilha([
      {
        CPF: "52998224725",
        CNES: "1234567",
        CBO: "223505",
        Jornada: 30,
        "Salário Base": 5000,
      },
      {
        CPF: "52998224725",
        CNES: "1234567",
        CBO: "",
        Jornada: 0,
        "Salário Base": 0,
      },
      {
        CPF: "11144477735",
        CNES: "",
        CBO: "322205",
        Jornada: 40,
        "Salário Base": 3000,
      },
    ]);
    expect(r.cpfs_duplicados).toBe(1);
    expect(r.sem_cnes).toBe(1);
    expect(r.jornada_invalida).toBe(1);
    expect(r.salario_invalido).toBe(1);
    expect(r.por_categoria.enfermeiro).toBe(1);
  });

  it("marca CNES alheio à instituição e CBO não elegível", () => {
    const r = auditarPlanilhaCarga(
      [
        {
          CPF: "52998224725",
          CNES: "7654321",
          CBO: "131210",
          Jornada: 40,
          "Salário Base": 4000,
        },
      ],
      ["1234567"],
    ).resumo;
    expect(r.cbo_invalido).toBe(1);
    expect(r.cnes_fora_instituicao).toBe(1);
  });

  it("13ª confere cadastro e CNES sem exigir a Planilha de Carga mensal", () => {
    const comp = { tipo_parcela: "decimo_terceiro", etapas_concluidas: {} };
    const parts = [{
      id: "p13", prestador_id: "prestador13",
      data_envio: null, data_retorno: null, sem_elegiveis: false,
      prestadores: { nome_instituicao: "Hospital" },
    }];
    const ctx = { ...base, comp, parts, cnes: [{ prestador_id: "prestador13", cnes: "1234567" }] };
    expect(pendenciasEtapa(1, ctx)).toEqual([]);
    expect(pendenciasEtapa(1, { ...ctx, cnes: [] })).toContain(
      "Hospital: cadastre ao menos um CNES no prestador",
    );
  });

  it("bloqueia a Etapa 1 quando a instituição não possui CNES mestre", () => {
    const comp = {
      etapas_concluidas: {},
      investsus_carga_em: "2026-09-15",
    };
    const parts = [
      {
        id: "p",
        prestador_id: "prestador-sem-cnes",
        data_envio: "2026-09-03",
        data_retorno: "2026-09-10",
        sem_elegiveis: true,
        prestadores: { nome_instituicao: "Instituição" },
      },
    ];
    expect(pendenciasEtapa(1, { ...base, comp, parts, arquivos: [], cnes: [] })).toContain(
      "Instituição: cadastre ao menos um CNES no prestador",
    );
  });

  it("não bloqueia a etapa 1 por ocorrências da planilha original", () => {
    const comp = {
      etapas_concluidas: {},
      investsus_carga_em: "2026-09-15",
    };
    const parts = [
      {
        id: "p",
        prestador_id: "prestador",
        data_envio: "2026-09-03",
        data_retorno: "2026-09-10",
        sem_elegiveis: false,
        auditoria_resumo: { erros: 2, ocorrencias: 2 },
        prestadores: { nome_instituicao: "Instituição" },
      },
    ];
    const arquivos = [{ participante_id: "p", categoria: "planilha_carga" }];
    const cnes = [{ prestador_id: "prestador", cnes: "1234567" }];
    expect(pendenciasEtapa(1, { ...base, comp, parts, arquivos, cnes })).toEqual([]);
  });
});

it("transferência calculada não converte parcelas desconhecidas em zero",()=>{expect(transferenciaFederalEsperada(null,0,0)).toBeNull();expect(transferenciaFederalEsperada(100,null,0)).toBeNull();expect(transferenciaFederalEsperada(100,0,null)).toBeNull();expect(transferenciaFederalEsperada(0,0,0)).toBe(0);});
