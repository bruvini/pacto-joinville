export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "14.5"
  }
  public: {
    Tables: {
      assinaturas_config: {
        Row: {
          ativo: boolean
          cargo: string
          codigo_sei: string | null
          created_at: string
          etapa: Database["public"]["Enums"]["etapa_processo"]
          id: string
          nome_servidor: string
          ordem: number
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          ativo?: boolean
          cargo: string
          codigo_sei?: string | null
          created_at?: string
          etapa: Database["public"]["Enums"]["etapa_processo"]
          id?: string
          nome_servidor: string
          ordem?: number
          updated_at?: string
        }
        Update: {
          ativo?: boolean
          cargo?: string
          codigo_sei?: string | null
          created_at?: string
          etapa?: Database["public"]["Enums"]["etapa_processo"]
          id?: string
          nome_servidor?: string
          ordem?: number
          updated_at?: string
        }
        Relationships: []
      }
      assinaturas_etapa: {
        Row: {
          assinado_em: string
          assinado_por: string | null
          bloco: string
          cargo: string | null
          created_at: string
          id: string
          lancamento_id: string
          servidor_nome: string | null
          slot: string
        }
        ComputedFields: never
        Insert: {
          assinado_em?: string
          assinado_por?: string | null
          bloco: string
          cargo?: string | null
          created_at?: string
          id?: string
          lancamento_id: string
          servidor_nome?: string | null
          slot: string
        }
        Update: {
          assinado_em?: string
          assinado_por?: string | null
          bloco?: string
          cargo?: string | null
          created_at?: string
          id?: string
          lancamento_id?: string
          servidor_nome?: string | null
          slot?: string
        }
        Relationships: [
          {
            foreignKeyName: "assinaturas_etapa_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
        ]
      }
      assinaturas_lancamento: {
        Row: {
          assinado: boolean
          assinado_em: string | null
          assinado_por: string | null
          cargo: string
          codigo_sei: string | null
          created_at: string
          etapa: Database["public"]["Enums"]["etapa_processo"]
          id: string
          lancamento_id: string
          nome_servidor: string
          ordem: number
        }
        ComputedFields: never
        Insert: {
          assinado?: boolean
          assinado_em?: string | null
          assinado_por?: string | null
          cargo: string
          codigo_sei?: string | null
          created_at?: string
          etapa: Database["public"]["Enums"]["etapa_processo"]
          id?: string
          lancamento_id: string
          nome_servidor: string
          ordem?: number
        }
        Update: {
          assinado?: boolean
          assinado_em?: string | null
          assinado_por?: string | null
          cargo?: string
          codigo_sei?: string | null
          created_at?: string
          etapa?: Database["public"]["Enums"]["etapa_processo"]
          id?: string
          lancamento_id?: string
          nome_servidor?: string
          ordem?: number
        }
        Relationships: [
          {
            foreignKeyName: "assinaturas_lancamento_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
        ]
      }
      assinaturas_lote_evidencias: {
        Row: {
          assinatura_id: string
          bloco: string
          cargo: string
          confirmado_por: string
          id: string
          link_sei: string
          modulo: string
          registrado_em: string
          registro_id: string
          signatario_nome: string
          slot: string
          tipo_documento: string
        }
        ComputedFields: never
        Insert: {
          assinatura_id: string
          bloco: string
          cargo: string
          confirmado_por: string
          id?: string
          link_sei: string
          modulo: string
          registrado_em?: string
          registro_id: string
          signatario_nome: string
          slot: string
          tipo_documento: string
        }
        Update: {
          assinatura_id?: string
          bloco?: string
          cargo?: string
          confirmado_por?: string
          id?: string
          link_sei?: string
          modulo?: string
          registrado_em?: string
          registro_id?: string
          signatario_nome?: string
          slot?: string
          tipo_documento?: string
        }
        Relationships: []
      }
      assinaturas_manual_override: {
        Row: {
          nome_novo: string | null
          nome_original: string
          oculto: boolean
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          nome_novo?: string | null
          nome_original: string
          oculto?: boolean
          updated_at?: string
        }
        Update: {
          nome_novo?: string | null
          nome_original?: string
          oculto?: boolean
          updated_at?: string
        }
        Relationships: []
      }
      auditoria_pagamento_documentos: {
        Row: {
          campos_extraidos: NonNullable<Json>
          divergencias: NonNullable<Json>
          enviado_em: string
          enviado_por: string
          erro: string | null
          id: string
          lancamento_id: string
          modelo_ia: string | null
          modo_leitura: string | null
          nome_arquivo: string
          resumo_ia: string | null
          revisado_em: string | null
          revisado_por: string | null
          revisao_observacao: string | null
          sha256: string
          snapshot_lancamento: NonNullable<Json>
          status: string
          storage_path: string
          tamanho_bytes: number
        }
        ComputedFields: never
        Insert: {
          campos_extraidos?: NonNullable<Json>
          divergencias?: NonNullable<Json>
          enviado_em?: string
          enviado_por: string
          erro?: string | null
          id?: string
          lancamento_id: string
          modelo_ia?: string | null
          modo_leitura?: string | null
          nome_arquivo: string
          resumo_ia?: string | null
          revisado_em?: string | null
          revisado_por?: string | null
          revisao_observacao?: string | null
          sha256: string
          snapshot_lancamento?: NonNullable<Json>
          status?: string
          storage_path: string
          tamanho_bytes: number
        }
        Update: {
          campos_extraidos?: NonNullable<Json>
          divergencias?: NonNullable<Json>
          enviado_em?: string
          enviado_por?: string
          erro?: string | null
          id?: string
          lancamento_id?: string
          modelo_ia?: string | null
          modo_leitura?: string | null
          nome_arquivo?: string
          resumo_ia?: string | null
          revisado_em?: string | null
          revisado_por?: string | null
          revisao_observacao?: string | null
          sha256?: string
          snapshot_lancamento?: NonNullable<Json>
          status?: string
          storage_path?: string
          tamanho_bytes?: number
        }
        Relationships: [
          {
            foreignKeyName: "auditoria_pagamento_documentos_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
        ]
      }
      cacon_arquivos: {
        Row: {
          categoria: string
          competencia_id: string
          enviado_em: string
          enviado_por: string | null
          enviado_por_nome: string | null
          id: string
          mime_type: string | null
          nome_original: string
          sha256: string
          storage_path: string
          tamanho: number | null
        }
        ComputedFields: never
        Insert: {
          categoria?: string
          competencia_id: string
          enviado_em?: string
          enviado_por?: string | null
          enviado_por_nome?: string | null
          id?: string
          mime_type?: string | null
          nome_original: string
          sha256: string
          storage_path: string
          tamanho?: number | null
        }
        Update: {
          categoria?: string
          competencia_id?: string
          enviado_em?: string
          enviado_por?: string | null
          enviado_por_nome?: string | null
          id?: string
          mime_type?: string | null
          nome_original?: string
          sha256?: string
          storage_path?: string
          tamanho?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "cacon_arquivos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "cacon_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      cacon_assinaturas: {
        Row: {
          assinado_em: string
          assinado_por: string | null
          cargo: string
          competencia_id: string
          id: string
          servidor_nome: string
          slot: string
        }
        ComputedFields: never
        Insert: {
          assinado_em?: string
          assinado_por?: string | null
          cargo?: string
          competencia_id: string
          id?: string
          servidor_nome: string
          slot?: string
        }
        Update: {
          assinado_em?: string
          assinado_por?: string | null
          cargo?: string
          competencia_id?: string
          id?: string
          servidor_nome?: string
          slot?: string
        }
        Relationships: [
          {
            foreignKeyName: "cacon_assinaturas_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "cacon_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      cacon_competencias: {
        Row: {
          auditoria: NonNullable<Json>
          competencia: string
          created_at: string
          created_by: string | null
          data_recebimento: string | null
          dias_enteral: number | null
          dias_oral: number | null
          encaminhado_por: string | null
          encaminhado_por_nome: string | null
          encaminhado_ses_ufi_em: string | null
          extracao: NonNullable<Json>
          hmsj_anexo_link: string | null
          hmsj_anexo_numero: string | null
          hmsj_memorando_link: string | null
          hmsj_memorando_numero: string | null
          id: string
          pacientes_enteral: number | null
          pacientes_oral: number | null
          portaria_referencia: string
          portaria_sei_link: string | null
          portaria_sei_numero: string
          prestador_id: string
          processado_em: string | null
          relatorio_gerado_em: string | null
          sms_memorando_data: string | null
          sms_memorando_link: string | null
          sms_memorando_numero: string | null
          status: string
          total_unidades: number | null
          updated_at: string
          updated_by: string | null
          valor_fornecido: number | null
          valor_medio_dia: number | null
          valor_medio_unitario: number | null
        }
        ComputedFields: never
        Insert: {
          auditoria?: NonNullable<Json>
          competencia: string
          created_at?: string
          created_by?: string | null
          data_recebimento?: string | null
          dias_enteral?: number | null
          dias_oral?: number | null
          encaminhado_por?: string | null
          encaminhado_por_nome?: string | null
          encaminhado_ses_ufi_em?: string | null
          extracao?: NonNullable<Json>
          hmsj_anexo_link?: string | null
          hmsj_anexo_numero?: string | null
          hmsj_memorando_link?: string | null
          hmsj_memorando_numero?: string | null
          id?: string
          pacientes_enteral?: number | null
          pacientes_oral?: number | null
          portaria_referencia?: string
          portaria_sei_link?: string | null
          portaria_sei_numero?: string
          prestador_id: string
          processado_em?: string | null
          relatorio_gerado_em?: string | null
          sms_memorando_data?: string | null
          sms_memorando_link?: string | null
          sms_memorando_numero?: string | null
          status?: string
          total_unidades?: number | null
          updated_at?: string
          updated_by?: string | null
          valor_fornecido?: number | null
          valor_medio_dia?: number | null
          valor_medio_unitario?: number | null
        }
        Update: {
          auditoria?: NonNullable<Json>
          competencia?: string
          created_at?: string
          created_by?: string | null
          data_recebimento?: string | null
          dias_enteral?: number | null
          dias_oral?: number | null
          encaminhado_por?: string | null
          encaminhado_por_nome?: string | null
          encaminhado_ses_ufi_em?: string | null
          extracao?: NonNullable<Json>
          hmsj_anexo_link?: string | null
          hmsj_anexo_numero?: string | null
          hmsj_memorando_link?: string | null
          hmsj_memorando_numero?: string | null
          id?: string
          pacientes_enteral?: number | null
          pacientes_oral?: number | null
          portaria_referencia?: string
          portaria_sei_link?: string | null
          portaria_sei_numero?: string
          prestador_id?: string
          processado_em?: string | null
          relatorio_gerado_em?: string | null
          sms_memorando_data?: string | null
          sms_memorando_link?: string | null
          sms_memorando_numero?: string | null
          status?: string
          total_unidades?: number | null
          updated_at?: string
          updated_by?: string | null
          valor_fornecido?: number | null
          valor_medio_dia?: number | null
          valor_medio_unitario?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "cacon_competencias_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      cacon_logs: {
        Row: {
          acao: string
          competencia_id: string
          detalhes: NonNullable<Json>
          id: string
          ocorrido_em: string
          usuario_id: string | null
          usuario_nome: string | null
        }
        ComputedFields: never
        Insert: {
          acao: string
          competencia_id: string
          detalhes?: NonNullable<Json>
          id?: string
          ocorrido_em?: string
          usuario_id?: string | null
          usuario_nome?: string | null
        }
        Update: {
          acao?: string
          competencia_id?: string
          detalhes?: NonNullable<Json>
          id?: string
          ocorrido_em?: string
          usuario_id?: string | null
          usuario_nome?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "cacon_logs_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "cacon_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      convenios: {
        Row: {
          created_at: string
          data_inicio_vigencia: string | null
          dia_fim_execucao: number | null
          dia_inicio_execucao: number | null
          exige_prestacao_contas: boolean
          exige_relatorio_analise: boolean
          id: string
          link_processo_sei: string | null
          modelo_fluxo: string
          numero_processo_sei_mae: string | null
          objeto: string | null
          pagamento_pontual: boolean
          prazo_atesto_meses: number
          prazo_prestacao_contas_dias: number | null
          prazo_retorno_cgm_dias: number | null
          prazo_retorno_entidade_dias: number | null
          prestador_id: string
          status_convenio: Database["public"]["Enums"]["status_convenio"]
          teto_mensal: number | null
          total_parcelas: number | null
          updated_at: string
          valor_total: number | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          data_inicio_vigencia?: string | null
          dia_fim_execucao?: number | null
          dia_inicio_execucao?: number | null
          exige_prestacao_contas?: boolean
          exige_relatorio_analise?: boolean
          id?: string
          link_processo_sei?: string | null
          modelo_fluxo?: string
          numero_processo_sei_mae?: string | null
          objeto?: string | null
          pagamento_pontual?: boolean
          prazo_atesto_meses?: number
          prazo_prestacao_contas_dias?: number | null
          prazo_retorno_cgm_dias?: number | null
          prazo_retorno_entidade_dias?: number | null
          prestador_id: string
          status_convenio?: Database["public"]["Enums"]["status_convenio"]
          teto_mensal?: number | null
          total_parcelas?: number | null
          updated_at?: string
          valor_total?: number | null
        }
        Update: {
          created_at?: string
          data_inicio_vigencia?: string | null
          dia_fim_execucao?: number | null
          dia_inicio_execucao?: number | null
          exige_prestacao_contas?: boolean
          exige_relatorio_analise?: boolean
          id?: string
          link_processo_sei?: string | null
          modelo_fluxo?: string
          numero_processo_sei_mae?: string | null
          objeto?: string | null
          pagamento_pontual?: boolean
          prazo_atesto_meses?: number
          prazo_prestacao_contas_dias?: number | null
          prazo_retorno_cgm_dias?: number | null
          prazo_retorno_entidade_dias?: number | null
          prestador_id?: string
          status_convenio?: Database["public"]["Enums"]["status_convenio"]
          teto_mensal?: number | null
          total_parcelas?: number | null
          updated_at?: string
          valor_total?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "convenios_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      ec_cnes_instituicoes: {
        Row: {
          cnes: string
          informacao: string
          informado_em: string
          prestador_id: string
        }
        ComputedFields: never
        Insert: {
          cnes: string
          informacao?: string
          informado_em?: string
          prestador_id: string
        }
        Update: {
          cnes?: string
          informacao?: string
          informado_em?: string
          prestador_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "ec_cnes_instituicoes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: true
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_arquivos: {
        Row: {
          categoria: string
          competencia_id: string
          enviado_em: string
          enviado_por: string | null
          id: string
          nome_original: string
          sha256: string
          storage_path: string
          tamanho: number
        }
        ComputedFields: never
        Insert: {
          categoria: string
          competencia_id: string
          enviado_em?: string
          enviado_por?: string | null
          id?: string
          nome_original: string
          sha256: string
          storage_path: string
          tamanho: number
        }
        Update: {
          categoria?: string
          competencia_id?: string
          enviado_em?: string
          enviado_por?: string | null
          id?: string
          nome_original?: string
          sha256?: string
          storage_path?: string
          tamanho?: number
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_arquivos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_atesto_escolhas: {
        Row: {
          automatico_no_ato: number | null
          competencia_id: string | null
          escolhido_em: string
          escolhido_por: string
          id: string
          lancamento_id: string
          manual_no_ato: number | null
          motivo: string
          origem_anterior: string | null
          origem_nova: string
          sei: string
          valor_anterior: number | null
          valor_novo: number | null
        }
        ComputedFields: never
        Insert: {
          automatico_no_ato?: number | null
          competencia_id?: string | null
          escolhido_em?: string
          escolhido_por: string
          id?: string
          lancamento_id: string
          manual_no_ato?: number | null
          motivo: string
          origem_anterior?: string | null
          origem_nova: string
          sei: string
          valor_anterior?: number | null
          valor_novo?: number | null
        }
        Update: {
          automatico_no_ato?: number | null
          competencia_id?: string | null
          escolhido_em?: string
          escolhido_por?: string
          id?: string
          lancamento_id?: string
          manual_no_ato?: number | null
          motivo?: string
          origem_anterior?: string | null
          origem_nova?: string
          sei?: string
          valor_anterior?: number | null
          valor_novo?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_atesto_escolhas_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_atesto_escolhas_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_atos_especiais: {
        Row: {
          aba: string
          arquivo_id: string | null
          autor: string
          competencia_id: string
          documento_sei: string | null
          fundamento: string
          id: string
          norma: string
          registrado_em: string
          regra_comprovada: boolean
          vigencia_fim: string | null
          vigencia_inicio: string | null
        }
        ComputedFields: never
        Insert: {
          aba: string
          arquivo_id?: string | null
          autor?: string
          competencia_id: string
          documento_sei?: string | null
          fundamento?: string
          id?: string
          norma: string
          registrado_em?: string
          regra_comprovada?: boolean
          vigencia_fim?: string | null
          vigencia_inicio?: string | null
        }
        Update: {
          aba?: string
          arquivo_id?: string | null
          autor?: string
          competencia_id?: string
          documento_sei?: string | null
          fundamento?: string
          id?: string
          norma?: string
          registrado_em?: string
          regra_comprovada?: boolean
          vigencia_fim?: string | null
          vigencia_inicio?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_atos_especiais_arquivo_id_fkey"
            columns: ["arquivo_id"]
            isOneToOne: false
            referencedRelation: "eletivas_arquivos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_atos_especiais_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_competencias: {
        Row: {
          arquivada_em: string | null
          arquivada_motivo: string | null
          arquivada_por: string | null
          atualizado_em: string
          cnes: string
          competencia: string
          correcoes: NonNullable<Json>
          criado_em: string
          criado_por: string | null
          documentos: NonNullable<Json>
          ec_execucao_id: string | null
          ec_fontes_snapshot: Json | null
          ec_motor_versao: string | null
          ec_origem_execucao: string | null
          ec_processado_em: string | null
          ec_validado_em: string | null
          ec_validado_por: string | null
          fechado_em: string | null
          fechado_por: string | null
          id: string
          lancamento_id: string | null
          observacao: string | null
          prestador_id: string
          status: string
          valor_fechado: number | null
        }
        ComputedFields: never
        Insert: {
          arquivada_em?: string | null
          arquivada_motivo?: string | null
          arquivada_por?: string | null
          atualizado_em?: string
          cnes?: string
          competencia: string
          correcoes?: NonNullable<Json>
          criado_em?: string
          criado_por?: string | null
          documentos?: NonNullable<Json>
          ec_execucao_id?: string | null
          ec_fontes_snapshot?: Json | null
          ec_motor_versao?: string | null
          ec_origem_execucao?: string | null
          ec_processado_em?: string | null
          ec_validado_em?: string | null
          ec_validado_por?: string | null
          fechado_em?: string | null
          fechado_por?: string | null
          id?: string
          lancamento_id?: string | null
          observacao?: string | null
          prestador_id: string
          status?: string
          valor_fechado?: number | null
        }
        Update: {
          arquivada_em?: string | null
          arquivada_motivo?: string | null
          arquivada_por?: string | null
          atualizado_em?: string
          cnes?: string
          competencia?: string
          correcoes?: NonNullable<Json>
          criado_em?: string
          criado_por?: string | null
          documentos?: NonNullable<Json>
          ec_execucao_id?: string | null
          ec_fontes_snapshot?: Json | null
          ec_motor_versao?: string | null
          ec_origem_execucao?: string | null
          ec_processado_em?: string | null
          ec_validado_em?: string | null
          ec_validado_por?: string | null
          fechado_em?: string | null
          fechado_por?: string | null
          id?: string
          lancamento_id?: string | null
          observacao?: string | null
          prestador_id?: string
          status?: string
          valor_fechado?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_competencias_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: true
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_competencias_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_comunicacoes: {
        Row: {
          aih: string | null
          assinatura: string
          assunto: string | null
          atualizado_em: string
          atualizado_por: string
          competencia_id: string
          criado_em: string
          destino: string
          enviada_em: string | null
          enviada_por: string | null
          fluxo_id: string | null
          id: string
          item_id: string | null
          protocolo: string | null
          referencia: string
          situacao: string
          tipo: string
          versao: number
        }
        ComputedFields: never
        Insert: {
          aih?: string | null
          assinatura: string
          assunto?: string | null
          atualizado_em?: string
          atualizado_por: string
          competencia_id: string
          criado_em?: string
          destino: string
          enviada_em?: string | null
          enviada_por?: string | null
          fluxo_id?: string | null
          id?: string
          item_id?: string | null
          protocolo?: string | null
          referencia: string
          situacao: string
          tipo: string
          versao?: number
        }
        Update: {
          aih?: string | null
          assinatura?: string
          assunto?: string | null
          atualizado_em?: string
          atualizado_por?: string
          competencia_id?: string
          criado_em?: string
          destino?: string
          enviada_em?: string | null
          enviada_por?: string | null
          fluxo_id?: string | null
          id?: string
          item_id?: string | null
          protocolo?: string | null
          referencia?: string
          situacao?: string
          tipo?: string
          versao?: number
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_comunicacoes_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_comunicacoes_fluxo_id_fkey"
            columns: ["fluxo_id"]
            isOneToOne: false
            referencedRelation: "eletivas_fpo_fluxos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_comunicacoes_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "eletivas_itens"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_comunicacoes_eventos: {
        Row: {
          acao: string
          assunto: string | null
          autor: string
          competencia_id: string
          comunicacao_id: string
          conteudo_md5: string | null
          destino_anterior: string | null
          destino_novo: string
          id: number
          justificativa: string
          protocolo: string | null
          registrado_em: string
          situacao_anterior: string | null
          situacao_nova: string
        }
        ComputedFields: never
        Insert: {
          acao: string
          assunto?: string | null
          autor: string
          competencia_id: string
          comunicacao_id: string
          conteudo_md5?: string | null
          destino_anterior?: string | null
          destino_novo: string
          id?: never
          justificativa: string
          protocolo?: string | null
          registrado_em?: string
          situacao_anterior?: string | null
          situacao_nova: string
        }
        Update: {
          acao?: string
          assunto?: string | null
          autor?: string
          competencia_id?: string
          comunicacao_id?: string
          conteudo_md5?: string | null
          destino_anterior?: string | null
          destino_novo?: string
          id?: never
          justificativa?: string
          protocolo?: string | null
          registrado_em?: string
          situacao_anterior?: string | null
          situacao_nova?: string
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_comunicacoes_eventos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_comunicacoes_eventos_comunicacao_id_fkey"
            columns: ["comunicacao_id"]
            isOneToOne: false
            referencedRelation: "eletivas_comunicacoes"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_correcoes: {
        Row: {
          aihs: string[]
          competencia_id: string
          competencia_origem: string
          criado_em: string
          criado_por: string | null
          documento_sei: string
          fingerprint: string
          fonte_origem: string
          id: string
          justificativa_revisao: string | null
          motivo: string
          origem_legada_indice: number | null
          prestador_id: string
          referencia_origem: string
          revisado_em: string | null
          revisado_por: string | null
          status: string
          valor: number
        }
        ComputedFields: never
        Insert: {
          aihs?: string[]
          competencia_id: string
          competencia_origem: string
          criado_em?: string
          criado_por?: string | null
          documento_sei: string
          fingerprint: string
          fonte_origem: string
          id?: string
          justificativa_revisao?: string | null
          motivo: string
          origem_legada_indice?: number | null
          prestador_id: string
          referencia_origem: string
          revisado_em?: string | null
          revisado_por?: string | null
          status?: string
          valor: number
        }
        Update: {
          aihs?: string[]
          competencia_id?: string
          competencia_origem?: string
          criado_em?: string
          criado_por?: string | null
          documento_sei?: string
          fingerprint?: string
          fonte_origem?: string
          id?: string
          justificativa_revisao?: string | null
          motivo?: string
          origem_legada_indice?: number | null
          prestador_id?: string
          referencia_origem?: string
          revisado_em?: string | null
          revisado_por?: string | null
          status?: string
          valor?: number
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_correcoes_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_correcoes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_decisoes_revisoes: {
        Row: {
          autor: string
          competencia_id: string
          decisao_anterior: string | null
          decisao_nova: string
          id: number
          item_id: string
          justificativa_anterior: string | null
          justificativa_nova: string
          motivo_revisao: string | null
          registrado_em: string
          versao: number
        }
        ComputedFields: never
        Insert: {
          autor: string
          competencia_id: string
          decisao_anterior?: string | null
          decisao_nova: string
          id?: never
          item_id: string
          justificativa_anterior?: string | null
          justificativa_nova: string
          motivo_revisao?: string | null
          registrado_em?: string
          versao: number
        }
        Update: {
          autor?: string
          competencia_id?: string
          decisao_anterior?: string | null
          decisao_nova?: string
          id?: never
          item_id?: string
          justificativa_anterior?: string | null
          justificativa_nova?: string
          motivo_revisao?: string | null
          registrado_em?: string
          versao?: number
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_decisoes_revisoes_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_decisoes_revisoes_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "eletivas_itens"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_eventos: {
        Row: {
          autor: string | null
          competencia_id: string
          dados: NonNullable<Json>
          id: number
          ocorrido_em: string
          tipo: string
        }
        ComputedFields: never
        Insert: {
          autor?: string | null
          competencia_id: string
          dados?: NonNullable<Json>
          id?: never
          ocorrido_em?: string
          tipo: string
        }
        Update: {
          autor?: string | null
          competencia_id?: string
          dados?: NonNullable<Json>
          id?: never
          ocorrido_em?: string
          tipo?: string
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_eventos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_exclusoes: {
        Row: {
          caminhos_storage: string[]
          cnes: string
          competencia: string
          competencia_id_original: string
          eventos_json: NonNullable<Json>
          excluido_em: string
          excluido_por: string
          id: string
          lancamento_id: string | null
          limpeza_storage_em: string | null
          limpeza_storage_por: string | null
          motivo: string
          observacao: string | null
          prestador_id: string
          resumo_exclusao: NonNullable<Json>
        }
        ComputedFields: never
        Insert: {
          caminhos_storage?: string[]
          cnes: string
          competencia: string
          competencia_id_original: string
          eventos_json: NonNullable<Json>
          excluido_em?: string
          excluido_por: string
          id?: string
          lancamento_id?: string | null
          limpeza_storage_em?: string | null
          limpeza_storage_por?: string | null
          motivo: string
          observacao?: string | null
          prestador_id: string
          resumo_exclusao?: NonNullable<Json>
        }
        Update: {
          caminhos_storage?: string[]
          cnes?: string
          competencia?: string
          competencia_id_original?: string
          eventos_json?: NonNullable<Json>
          excluido_em?: string
          excluido_por?: string
          id?: string
          lancamento_id?: string | null
          limpeza_storage_em?: string | null
          limpeza_storage_por?: string | null
          motivo?: string
          observacao?: string | null
          prestador_id?: string
          resumo_exclusao?: NonNullable<Json>
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_exclusoes_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_exclusoes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_fase8_autorizacoes: {
        Row: {
          autorizado_em: string
          autorizado_por: string
          documento_sei: string
          id: string
          justificativa: string
          motivo_revogacao: string | null
          prestador_id: string
          revogado_em: string | null
          revogado_por: string | null
        }
        ComputedFields: never
        Insert: {
          autorizado_em?: string
          autorizado_por: string
          documento_sei: string
          id?: string
          justificativa: string
          motivo_revogacao?: string | null
          prestador_id: string
          revogado_em?: string | null
          revogado_por?: string | null
        }
        Update: {
          autorizado_em?: string
          autorizado_por?: string
          documento_sei?: string
          id?: string
          justificativa?: string
          motivo_revogacao?: string | null
          prestador_id?: string
          revogado_em?: string | null
          revogado_por?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_fase8_autorizacoes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: true
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_fase8_eventos: {
        Row: {
          acao: string
          dados: NonNullable<Json>
          id: number
          ocorrido_em: string
          prestador_id: string
          responsavel: string
          validacao_id: string | null
        }
        ComputedFields: never
        Insert: {
          acao: string
          dados?: NonNullable<Json>
          id?: never
          ocorrido_em?: string
          prestador_id: string
          responsavel: string
          validacao_id?: string | null
        }
        Update: {
          acao?: string
          dados?: NonNullable<Json>
          id?: never
          ocorrido_em?: string
          prestador_id?: string
          responsavel?: string
          validacao_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_fase8_eventos_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_fase8_eventos_validacao_id_fkey"
            columns: ["validacao_id"]
            isOneToOne: false
            referencedRelation: "eletivas_fase8_validacoes"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_fase8_validacoes: {
        Row: {
          competencia_id: string
          divergencias_financeiras: number
          divergencias_funcionais: number
          documento_sei: string
          execucao_id: string
          hash_html: string
          hash_manifesto: string
          hash_react: string
          id: string
          justificativa: string
          perfil: string
          prestador_id: string
          responsavel: string
          validacao_fiscal_declarada: boolean
          validado_em: string
          verificacoes: NonNullable<Json>
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          divergencias_financeiras: number
          divergencias_funcionais: number
          documento_sei: string
          execucao_id: string
          hash_html: string
          hash_manifesto: string
          hash_react: string
          id?: string
          justificativa: string
          perfil: string
          prestador_id: string
          responsavel: string
          validacao_fiscal_declarada?: boolean
          validado_em?: string
          verificacoes: NonNullable<Json>
        }
        Update: {
          competencia_id?: string
          divergencias_financeiras?: number
          divergencias_funcionais?: number
          documento_sei?: string
          execucao_id?: string
          hash_html?: string
          hash_manifesto?: string
          hash_react?: string
          id?: string
          justificativa?: string
          perfil?: string
          prestador_id?: string
          responsavel?: string
          validacao_fiscal_declarada?: boolean
          validado_em?: string
          verificacoes?: NonNullable<Json>
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_fase8_validacoes_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: true
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_fase8_validacoes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_fechamentos: {
        Row: {
          competencia_id: string
          conteudo_md5: string
          dados_snapshot: NonNullable<Json>
          execucao_id: string
          fechamento_autor: string
          fechamento_em: string
          fontes_snapshot: NonNullable<Json>
          id: string
          justificativa: string
          motor_versao: string
          revisao: number
          sei_conferencia: string
          valor_fechado: number
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          conteudo_md5: string
          dados_snapshot: NonNullable<Json>
          execucao_id: string
          fechamento_autor: string
          fechamento_em?: string
          fontes_snapshot: NonNullable<Json>
          id?: string
          justificativa: string
          motor_versao: string
          revisao: number
          sei_conferencia: string
          valor_fechado: number
        }
        Update: {
          competencia_id?: string
          conteudo_md5?: string
          dados_snapshot?: NonNullable<Json>
          execucao_id?: string
          fechamento_autor?: string
          fechamento_em?: string
          fontes_snapshot?: NonNullable<Json>
          id?: string
          justificativa?: string
          motor_versao?: string
          revisao?: number
          sei_conferencia?: string
          valor_fechado?: number
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_fechamentos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_fpo_fluxos: {
        Row: {
          aih: string
          atualizado_em: string
          atualizado_por: string | null
          competencia_id: string
          criado_em: string
          criado_por: string
          documento_sei: string | null
          etapa: number
          id: string
          item_id: string | null
          observacao: string | null
          situacao: string
          valor_estimado: number
          versao: number
        }
        ComputedFields: never
        Insert: {
          aih: string
          atualizado_em?: string
          atualizado_por?: string | null
          competencia_id: string
          criado_em?: string
          criado_por: string
          documento_sei?: string | null
          etapa?: number
          id?: string
          item_id?: string | null
          observacao?: string | null
          situacao?: string
          valor_estimado?: number
          versao?: number
        }
        Update: {
          aih?: string
          atualizado_em?: string
          atualizado_por?: string | null
          competencia_id?: string
          criado_em?: string
          criado_por?: string
          documento_sei?: string | null
          etapa?: number
          id?: string
          item_id?: string | null
          observacao?: string | null
          situacao?: string
          valor_estimado?: number
          versao?: number
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_fpo_fluxos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_fpo_fluxos_item_id_fkey"
            columns: ["item_id"]
            isOneToOne: false
            referencedRelation: "eletivas_itens"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_fpo_fluxos_eventos: {
        Row: {
          acao: string
          autor: string
          competencia_id: string
          criado_em: string
          documento_sei: string | null
          etapa_anterior: number | null
          etapa_nova: number | null
          fluxo_id: string
          id: number
          justificativa: string
        }
        ComputedFields: never
        Insert: {
          acao: string
          autor: string
          competencia_id: string
          criado_em?: string
          documento_sei?: string | null
          etapa_anterior?: number | null
          etapa_nova?: number | null
          fluxo_id: string
          id?: never
          justificativa: string
        }
        Update: {
          acao?: string
          autor?: string
          competencia_id?: string
          criado_em?: string
          documento_sei?: string | null
          etapa_anterior?: number | null
          etapa_nova?: number | null
          fluxo_id?: string
          id?: never
          justificativa?: string
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_fpo_fluxos_eventos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_fpo_fluxos_eventos_fluxo_id_fkey"
            columns: ["fluxo_id"]
            isOneToOne: false
            referencedRelation: "eletivas_fpo_fluxos"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_fpo_programacoes: {
        Row: {
          autor: string
          competencia_id: string
          competencia_programacao: string
          documento_sei: string
          fundamento: string
          id: string
          link_sei: string
          procedimento: string
          registrado_em: string
          valor_federal_unitario: number
          vigencia_fim: string
          vigencia_inicio: string
        }
        ComputedFields: never
        Insert: {
          autor?: string
          competencia_id: string
          competencia_programacao: string
          documento_sei: string
          fundamento: string
          id?: string
          link_sei: string
          procedimento: string
          registrado_em?: string
          valor_federal_unitario: number
          vigencia_fim: string
          vigencia_inicio: string
        }
        Update: {
          autor?: string
          competencia_id?: string
          competencia_programacao?: string
          documento_sei?: string
          fundamento?: string
          id?: string
          link_sei?: string
          procedimento?: string
          registrado_em?: string
          valor_federal_unitario?: number
          vigencia_fim?: string
          vigencia_inicio?: string
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_fpo_programacoes_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_fpo_vinculos: {
        Row: {
          competencia_id: string
          correcao_id: string
          fluxo_id: string
          id: string
          justificativa: string
          vinculado_em: string
          vinculado_por: string
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          correcao_id: string
          fluxo_id: string
          id?: string
          justificativa: string
          vinculado_em?: string
          vinculado_por: string
        }
        Update: {
          competencia_id?: string
          correcao_id?: string
          fluxo_id?: string
          id?: string
          justificativa?: string
          vinculado_em?: string
          vinculado_por?: string
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_fpo_vinculos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_fpo_vinculos_correcao_id_fkey"
            columns: ["correcao_id"]
            isOneToOne: true
            referencedRelation: "eletivas_correcoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_fpo_vinculos_fluxo_id_fkey"
            columns: ["fluxo_id"]
            isOneToOne: false
            referencedRelation: "eletivas_fpo_fluxos"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_integracoes: {
        Row: {
          cancelado_em: string | null
          cancelado_por: string | null
          competencia: string
          competencia_id: string
          confirmado_em: string | null
          confirmado_por: string | null
          convenio_id: string
          diferenca: number
          fechamento_id: string
          id: string
          justificativa: string
          lancamento_id: string
          motivo_cancelamento: string | null
          prestador_id: string
          proposto_em: string
          proposto_por: string
          sei_autorizacao: string
          status: string
          valor_anterior: number | null
          valor_novo: number
        }
        ComputedFields: never
        Insert: {
          cancelado_em?: string | null
          cancelado_por?: string | null
          competencia: string
          competencia_id: string
          confirmado_em?: string | null
          confirmado_por?: string | null
          convenio_id: string
          diferenca: number
          fechamento_id: string
          id?: string
          justificativa: string
          lancamento_id: string
          motivo_cancelamento?: string | null
          prestador_id: string
          proposto_em?: string
          proposto_por: string
          sei_autorizacao: string
          status?: string
          valor_anterior?: number | null
          valor_novo: number
        }
        Update: {
          cancelado_em?: string | null
          cancelado_por?: string | null
          competencia?: string
          competencia_id?: string
          confirmado_em?: string | null
          confirmado_por?: string | null
          convenio_id?: string
          diferenca?: number
          fechamento_id?: string
          id?: string
          justificativa?: string
          lancamento_id?: string
          motivo_cancelamento?: string | null
          prestador_id?: string
          proposto_em?: string
          proposto_por?: string
          sei_autorizacao?: string
          status?: string
          valor_anterior?: number | null
          valor_novo?: number
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_integracoes_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_integracoes_convenio_id_fkey"
            columns: ["convenio_id"]
            isOneToOne: false
            referencedRelation: "convenios"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_integracoes_fechamento_id_fkey"
            columns: ["fechamento_id"]
            isOneToOne: false
            referencedRelation: "eletivas_fechamentos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_integracoes_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "eletivas_integracoes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_itens: {
        Row: {
          aih: string | null
          atualizado_em: string
          categoria: string
          chave: string
          competencia_id: string
          conferido_em: string | null
          conferido_por: string | null
          decisao: string | null
          decisao_versao: number
          descricao: string
          detalhe: NonNullable<Json>
          ec_execucao_id: string | null
          id: string
          justificativa: string | null
          origem: string
          procedimento: string | null
          situacao: string
          valor_esperado: number
          valor_publicado: number
        }
        ComputedFields: never
        Insert: {
          aih?: string | null
          atualizado_em?: string
          categoria: string
          chave: string
          competencia_id: string
          conferido_em?: string | null
          conferido_por?: string | null
          decisao?: string | null
          decisao_versao?: number
          descricao: string
          detalhe?: NonNullable<Json>
          ec_execucao_id?: string | null
          id?: string
          justificativa?: string | null
          origem?: string
          procedimento?: string | null
          situacao?: string
          valor_esperado?: number
          valor_publicado?: number
        }
        Update: {
          aih?: string | null
          atualizado_em?: string
          categoria?: string
          chave?: string
          competencia_id?: string
          conferido_em?: string | null
          conferido_por?: string | null
          decisao?: string | null
          decisao_versao?: number
          descricao?: string
          detalhe?: NonNullable<Json>
          ec_execucao_id?: string | null
          id?: string
          justificativa?: string | null
          origem?: string
          procedimento?: string | null
          situacao?: string
          valor_esperado?: number
          valor_publicado?: number
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_itens_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      eletivas_publicacoes_aih: {
        Row: {
          aih: string
          autor: string
          competencia_id: string
          documento_sei: string
          fundamento: string
          id: string
          link_sei: string
          registrado_em: string
          valor_publicado: number
        }
        ComputedFields: never
        Insert: {
          aih: string
          autor?: string
          competencia_id: string
          documento_sei: string
          fundamento: string
          id?: string
          link_sei: string
          registrado_em?: string
          valor_publicado: number
        }
        Update: {
          aih?: string
          autor?: string
          competencia_id?: string
          documento_sei?: string
          fundamento?: string
          id?: string
          link_sei?: string
          registrado_em?: string
          valor_publicado?: number
        }
        Relationships: [
          {
            foreignKeyName: "eletivas_publicacoes_aih_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "eletivas_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_ajustes_valor: {
        Row: {
          documento_sei_link: string
          documento_sei_numero: string
          emenda_id: string
          id: string
          motivo: string
          registrado_em: string
          registrado_por: string
          valor_anterior: number
          valor_novo: number
          variacao: number
        }
        ComputedFields: never
        Insert: {
          documento_sei_link: string
          documento_sei_numero: string
          emenda_id: string
          id?: string
          motivo: string
          registrado_em?: string
          registrado_por: string
          valor_anterior: number
          valor_novo: number
          variacao: number
        }
        Update: {
          documento_sei_link?: string
          documento_sei_numero?: string
          emenda_id?: string
          id?: string
          motivo?: string
          registrado_em?: string
          registrado_por?: string
          valor_anterior?: number
          valor_novo?: number
          variacao?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_ajustes_valor_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_ajustes_valor_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_ajustes_valor_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_anulacoes: {
        Row: {
          emenda_id: string
          id: string
          lancamento_id: string
          link_sei: string
          motivo: string
          numero_sei: string
          ocorrido_em: string
          processo_principal: string
          solicitacao_id: string
          usuario_id: string
          valor: number
        }
        ComputedFields: never
        Insert: {
          emenda_id: string
          id?: string
          lancamento_id: string
          link_sei: string
          motivo: string
          numero_sei: string
          ocorrido_em?: string
          processo_principal: string
          solicitacao_id: string
          usuario_id?: string
          valor: number
        }
        Update: {
          emenda_id?: string
          id?: string
          lancamento_id?: string
          link_sei?: string
          motivo?: string
          numero_sei?: string
          ocorrido_em?: string
          processo_principal?: string
          solicitacao_id?: string
          usuario_id?: string
          valor?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_anulacoes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_anulacoes_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["solicitacao_id"]
          },
        ]
      }
      emenda_assinaturas_conferidas: {
        Row: {
          cargo_signatario: string | null
          conferido_em: string
          conferido_por: string
          emenda_id: string
          id: string
          lancamento_id: string
          link_sei: string | null
          nome_signatario: string
          numero_sei: string | null
          papel: string
          signatario_config_id: string | null
        }
        ComputedFields: never
        Insert: {
          cargo_signatario?: string | null
          conferido_em?: string
          conferido_por?: string
          emenda_id: string
          id?: string
          lancamento_id: string
          link_sei?: string | null
          nome_signatario: string
          numero_sei?: string | null
          papel: string
          signatario_config_id?: string | null
        }
        Update: {
          cargo_signatario?: string | null
          conferido_em?: string
          conferido_por?: string
          emenda_id?: string
          id?: string
          lancamento_id?: string
          link_sei?: string | null
          nome_signatario?: string
          numero_sei?: string | null
          papel?: string
          signatario_config_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_assinaturas_conferidas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_assinaturas_conferidas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_assinaturas_conferidas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_assinaturas_conferidas_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_assinaturas_conferidas_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_assinaturas_conferidas_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_assinaturas_conferidas_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_assinaturas_conferidas_signatario_config_id_fkey"
            columns: ["signatario_config_id"]
            isOneToOne: false
            referencedRelation: "assinaturas_config"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_blocos_pagamento: {
        Row: {
          competencia_id: string
          data_pagamento: string
          data_programacao: string | null
          emenda_id: string
          id: string
          identificacao: string
          lancamento_id: string
          liberacao_id: string
          link_sei: string
          numero_sei: string
          programacao_link_sei: string | null
          programacao_numero_sei: string | null
          registrado_em: string
          registrado_por: string
          subempenho_id: string | null
          valor: number
          valor_programado: number | null
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          data_pagamento: string
          data_programacao?: string | null
          emenda_id: string
          id?: string
          identificacao: string
          lancamento_id: string
          liberacao_id: string
          link_sei: string
          numero_sei: string
          programacao_link_sei?: string | null
          programacao_numero_sei?: string | null
          registrado_em?: string
          registrado_por?: string
          subempenho_id?: string | null
          valor: number
          valor_programado?: number | null
        }
        Update: {
          competencia_id?: string
          data_pagamento?: string
          data_programacao?: string | null
          emenda_id?: string
          id?: string
          identificacao?: string
          lancamento_id?: string
          liberacao_id?: string
          link_sei?: string
          numero_sei?: string
          programacao_link_sei?: string | null
          programacao_numero_sei?: string | null
          registrado_em?: string
          registrado_por?: string
          subempenho_id?: string | null
          valor?: number
          valor_programado?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_blocos_pagamento_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_blocos_pagamento_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_blocos_pagamento_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_blocos_pagamento_lancamento_id_competencia_id_fkey"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_competencias_painel"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_blocos_pagamento_lancamento_id_competencia_id_fkey"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamento_meses"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_blocos_pagamento_liberacao_id_fkey"
            columns: ["liberacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_liberacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_pagamentos_subempenho_fk"
            columns: [
              "subempenho_id",
              "emenda_id",
              "lancamento_id",
              "competencia_id",
            ]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_subempenhos_painel"
            referencedColumns: [
              "subempenho_id",
              "emenda_id",
              "lancamento_id",
              "competencia_id",
            ]
          },
          {
            foreignKeyName: "emenda_pagamentos_subempenho_fk"
            columns: [
              "subempenho_id",
              "emenda_id",
              "lancamento_id",
              "competencia_id",
            ]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: [
              "id",
              "emenda_id",
              "lancamento_id",
              "competencia_id",
            ]
          },
        ]
      }
      emenda_competencias: {
        Row: {
          competencia: string
          created_at: string
          created_by: string
          emenda_id: string
          id: string
        }
        ComputedFields: never
        Insert: {
          competencia: string
          created_at?: string
          created_by?: string
          emenda_id: string
          id?: string
        }
        Update: {
          competencia?: string
          created_at?: string
          created_by?: string
          emenda_id?: string
          id?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_competencias_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_competencias_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_competencias_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_competencias_filhas: {
        Row: {
          competencia_id: string
          created_at: string
          created_by: string
          emenda_id: string
          id: string
          ordem: number
          parcela_convenio: number | null
          solicitacao_id: string
          status: string
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          created_at?: string
          created_by?: string
          emenda_id: string
          id?: string
          ordem: number
          parcela_convenio?: number | null
          solicitacao_id: string
          status?: string
        }
        Update: {
          competencia_id?: string
          created_at?: string
          created_by?: string
          emenda_id?: string
          id?: string
          ordem?: number
          parcela_convenio?: number | null
          solicitacao_id?: string
          status?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_competencias_filhas_competencia_id_emenda_id_fkey"
            columns: ["competencia_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_competencias"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_competencias_filhas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_competencias_filhas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_competencias_filhas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_competencias_filhas_solicitacao_id_emenda_id_fkey"
            columns: ["solicitacao_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_comprovantes: {
        Row: {
          competencia_id: string
          descricao: string | null
          emenda_id: string
          id: string
          lancamento_id: string
          link_sei: string
          numero_sei: string
          registrado_em: string
          registrado_por: string
          tipo: string
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          descricao?: string | null
          emenda_id: string
          id?: string
          lancamento_id: string
          link_sei: string
          numero_sei: string
          registrado_em?: string
          registrado_por?: string
          tipo: string
        }
        Update: {
          competencia_id?: string
          descricao?: string | null
          emenda_id?: string
          id?: string
          lancamento_id?: string
          link_sei?: string
          numero_sei?: string
          registrado_em?: string
          registrado_por?: string
          tipo?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_comprovantes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_comprovantes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_comprovantes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_comprovantes_lancamento_id_competencia_id_fkey"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_competencias_painel"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_comprovantes_lancamento_id_competencia_id_fkey"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamento_meses"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
        ]
      }
      emenda_conciliacoes_ne: {
        Row: {
          competencia_total: number
          competencias_sem_execucao: number | null
          conferido_em: string
          conferido_por: string
          emenda_id: string
          id: string
          lancamento_id: string
          link_sei: string
          modelo_financeiro: string | null
          numero_sei: string
          solicitacao_id: string
          total_anulado: number
          total_comprometido: number | null
          total_distribuido: number | null
          total_liberado: number
          total_pago: number
          total_pago_liquido: number | null
          valor_ne: number
        }
        ComputedFields: never
        Insert: {
          competencia_total: number
          competencias_sem_execucao?: number | null
          conferido_em?: string
          conferido_por?: string
          emenda_id: string
          id?: string
          lancamento_id: string
          link_sei: string
          modelo_financeiro?: string | null
          numero_sei: string
          solicitacao_id: string
          total_anulado: number
          total_comprometido?: number | null
          total_distribuido?: number | null
          total_liberado: number
          total_pago: number
          total_pago_liquido?: number | null
          valor_ne: number
        }
        Update: {
          competencia_total?: number
          competencias_sem_execucao?: number | null
          conferido_em?: string
          conferido_por?: string
          emenda_id?: string
          id?: string
          lancamento_id?: string
          link_sei?: string
          modelo_financeiro?: string | null
          numero_sei?: string
          solicitacao_id?: string
          total_anulado?: number
          total_comprometido?: number | null
          total_distribuido?: number | null
          total_liberado?: number
          total_pago?: number
          total_pago_liquido?: number | null
          valor_ne?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_conciliacoes_ne_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["solicitacao_id"]
          },
        ]
      }
      emenda_documentos: {
        Row: {
          categoria: string
          created_at: string
          created_by: string
          data_documento: string | null
          descricao: string
          emenda_id: string
          id: string
          link_sei: string
          numero_sei: string
          origem: string | null
          situacao: string
          tipo: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          categoria: string
          created_at?: string
          created_by?: string
          data_documento?: string | null
          descricao?: string
          emenda_id: string
          id?: string
          link_sei: string
          numero_sei: string
          origem?: string | null
          situacao?: string
          tipo: string
          updated_at?: string
        }
        Update: {
          categoria?: string
          created_at?: string
          created_by?: string
          data_documento?: string | null
          descricao?: string
          emenda_id?: string
          id?: string
          link_sei?: string
          numero_sei?: string
          origem?: string | null
          situacao?: string
          tipo?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_documentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_documentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_documentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_encerramentos_sem_execucao: {
        Row: {
          competencia_id: string
          emenda_id: string
          id: string
          justificativa: string
          lancamento_id: string
          link_sei: string
          numero_sei: string
          registrado_em: string
          registrado_por: string
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          emenda_id: string
          id?: string
          justificativa: string
          lancamento_id: string
          link_sei: string
          numero_sei: string
          registrado_em?: string
          registrado_por?: string
        }
        Update: {
          competencia_id?: string
          emenda_id?: string
          id?: string
          justificativa?: string
          lancamento_id?: string
          link_sei?: string
          numero_sei?: string
          registrado_em?: string
          registrado_por?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_encerramentos_sem_exec_lancamento_id_competencia_id_fkey"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: true
            referencedRelation: "emenda_f_competencias_painel"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_encerramentos_sem_exec_lancamento_id_competencia_id_fkey"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: true
            referencedRelation: "emenda_lancamento_meses"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_encerramentos_sem_execucao_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_encerramentos_sem_execucao_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_encerramentos_sem_execucao_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_envios_sefaz: {
        Row: {
          confirmado_em: string
          confirmado_por: string
          destino: string
          emenda_id: string
          id: string
          lancamento_id: string
        }
        ComputedFields: never
        Insert: {
          confirmado_em?: string
          confirmado_por?: string
          destino?: string
          emenda_id: string
          id?: string
          lancamento_id: string
        }
        Update: {
          confirmado_em?: string
          confirmado_por?: string
          destino?: string
          emenda_id?: string
          id?: string
          lancamento_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_envios_sefaz_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_envios_sefaz_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_envios_sefaz_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_envios_sefaz_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_envios_sefaz_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_envios_sefaz_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_envios_sefaz_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
        ]
      }
      emenda_etapas_documentais: {
        Row: {
          conferido_em: string
          conferido_por: string
          coord_orcamentos_confirmada: boolean
          dotacao: string | null
          emenda_id: string
          etapa: string
          fonte: string | null
          id: string
          lancamento_id: string
          link_sei: string | null
          numero_sei: string | null
          valor_solicitado: number | null
        }
        ComputedFields: never
        Insert: {
          conferido_em?: string
          conferido_por?: string
          coord_orcamentos_confirmada?: boolean
          dotacao?: string | null
          emenda_id: string
          etapa: string
          fonte?: string | null
          id?: string
          lancamento_id: string
          link_sei?: string | null
          numero_sei?: string | null
          valor_solicitado?: number | null
        }
        Update: {
          conferido_em?: string
          conferido_por?: string
          coord_orcamentos_confirmada?: boolean
          dotacao?: string | null
          emenda_id?: string
          etapa?: string
          fonte?: string | null
          id?: string
          lancamento_id?: string
          link_sei?: string | null
          numero_sei?: string | null
          valor_solicitado?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_etapas_documentais_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_etapas_documentais_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_etapas_documentais_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_etapas_documentais_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_etapas_documentais_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_etapas_documentais_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_etapas_documentais_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
        ]
      }
      emenda_fluxo_assinaturas: {
        Row: {
          cargo: string
          confirmado_em: string
          confirmado_por: string
          documento_id: string
          emenda_id: string
          id: string
          nome: string
          papel: string
          signatario_config_id: string | null
        }
        ComputedFields: never
        Insert: {
          cargo: string
          confirmado_em?: string
          confirmado_por?: string
          documento_id: string
          emenda_id: string
          id?: string
          nome: string
          papel: string
          signatario_config_id?: string | null
        }
        Update: {
          cargo?: string
          confirmado_em?: string
          confirmado_por?: string
          documento_id?: string
          emenda_id?: string
          id?: string
          nome?: string
          papel?: string
          signatario_config_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_fluxo_assinaturas_documento_id_fkey"
            columns: ["documento_id"]
            isOneToOne: false
            referencedRelation: "emenda_fluxo_documentos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_fluxo_assinaturas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_fluxo_assinaturas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_fluxo_assinaturas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_fluxo_assinaturas_signatario_config_id_fkey"
            columns: ["signatario_config_id"]
            isOneToOne: false
            referencedRelation: "assinaturas_config"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_fluxo_documentos: {
        Row: {
          anulacao_id: string | null
          atualizado_em: string
          competencia_id: string | null
          contexto: string
          criado_em: string
          dados: NonNullable<Json>
          emenda_id: string
          enviado_em: string | null
          enviado_por: string | null
          id: string
          lancamento_id: string
          liberacao_id: string | null
          pagamento_id: string | null
          reaberto_em: string | null
        }
        ComputedFields: never
        Insert: {
          anulacao_id?: string | null
          atualizado_em?: string
          competencia_id?: string | null
          contexto: string
          criado_em?: string
          dados?: NonNullable<Json>
          emenda_id: string
          enviado_em?: string | null
          enviado_por?: string | null
          id?: string
          lancamento_id: string
          liberacao_id?: string | null
          pagamento_id?: string | null
          reaberto_em?: string | null
        }
        Update: {
          anulacao_id?: string | null
          atualizado_em?: string
          competencia_id?: string | null
          contexto?: string
          criado_em?: string
          dados?: NonNullable<Json>
          emenda_id?: string
          enviado_em?: string | null
          enviado_por?: string | null
          id?: string
          lancamento_id?: string
          liberacao_id?: string | null
          pagamento_id?: string | null
          reaberto_em?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_fluxo_documentos_anulacao_id_fkey"
            columns: ["anulacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_anulacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_fluxo_documentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_fluxo_documentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_fluxo_documentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_fluxo_documentos_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id"]
          },
          {
            foreignKeyName: "emenda_fluxo_documentos_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_fluxo_documentos_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id"]
          },
          {
            foreignKeyName: "emenda_fluxo_documentos_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id"]
          },
          {
            foreignKeyName: "emenda_fluxo_documentos_liberacao_id_fkey"
            columns: ["liberacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_liberacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_fluxo_documentos_pagamento_id_fkey"
            columns: ["pagamento_id"]
            isOneToOne: false
            referencedRelation: "emenda_blocos_pagamento"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_fontes: {
        Row: {
          ativa: boolean
          created_at: string
          created_by: string
          documento_sei_link: string | null
          documento_sei_numero: string | null
          dotacao: string
          emenda_id: string
          exercicio: number
          fonte: string
          id: string
          observacoes: string
          updated_at: string
          valor_referencia: number | null
        }
        ComputedFields: never
        Insert: {
          ativa?: boolean
          created_at?: string
          created_by?: string
          documento_sei_link?: string | null
          documento_sei_numero?: string | null
          dotacao: string
          emenda_id: string
          exercicio: number
          fonte: string
          id?: string
          observacoes?: string
          updated_at?: string
          valor_referencia?: number | null
        }
        Update: {
          ativa?: boolean
          created_at?: string
          created_by?: string
          documento_sei_link?: string | null
          documento_sei_numero?: string | null
          dotacao?: string
          emenda_id?: string
          exercicio?: number
          fonte?: string
          id?: string
          observacoes?: string
          updated_at?: string
          valor_referencia?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_fontes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_fontes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_fontes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_historico: {
        Row: {
          acao: string
          anterior: Json | null
          emenda_id: string
          id: string
          novo: Json | null
          ocorrido_em: string
          registro_id: string
          tabela: string
          usuario_id: string | null
        }
        ComputedFields: never
        Insert: {
          acao: string
          anterior?: Json | null
          emenda_id: string
          id?: string
          novo?: Json | null
          ocorrido_em?: string
          registro_id: string
          tabela: string
          usuario_id?: string | null
        }
        Update: {
          acao?: string
          anterior?: Json | null
          emenda_id?: string
          id?: string
          novo?: Json | null
          ocorrido_em?: string
          registro_id?: string
          tabela?: string
          usuario_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_historico_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_historico_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_historico_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_l4_reaberturas: {
        Row: {
          conciliacao_id: string
          data_documento: string
          emenda_id: string
          id: string
          lancamento_id: string
          link_sei: string
          motivo: string
          numero_sei: string
          registrado_em: string
          registrado_por: string
          snapshot_anterior: NonNullable<Json>
          solicitacao_id: string
        }
        ComputedFields: never
        Insert: {
          conciliacao_id: string
          data_documento: string
          emenda_id: string
          id: string
          lancamento_id: string
          link_sei: string
          motivo: string
          numero_sei: string
          registrado_em?: string
          registrado_por: string
          snapshot_anterior: NonNullable<Json>
          solicitacao_id: string
        }
        Update: {
          conciliacao_id?: string
          data_documento?: string
          emenda_id?: string
          id?: string
          lancamento_id?: string
          link_sei?: string
          motivo?: string
          numero_sei?: string
          registrado_em?: string
          registrado_por?: string
          snapshot_anterior?: NonNullable<Json>
          solicitacao_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_l4_reaberturas_conciliacao_id_fkey"
            columns: ["conciliacao_id"]
            isOneToOne: true
            referencedRelation: "emenda_conciliacoes_ne"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_conciliacao_id_fkey"
            columns: ["conciliacao_id"]
            isOneToOne: true
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["conciliacao_vigente_id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_conciliacao_id_fkey"
            columns: ["conciliacao_id"]
            isOneToOne: true
            referencedRelation: "emenda_l4_conciliacoes_vigentes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_l4_reaberturas_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["solicitacao_id"]
          },
        ]
      }
      emenda_lancamento_meses: {
        Row: {
          competencia_id: string
          created_at: string
          emenda_id: string
          id: string
          lancamento_id: string
          liberacoes_minimas: number
          ordem: number
          parcela_convenio: number
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          created_at?: string
          emenda_id: string
          id?: string
          lancamento_id: string
          liberacoes_minimas?: number
          ordem: number
          parcela_convenio: number
        }
        Update: {
          competencia_id?: string
          created_at?: string
          emenda_id?: string
          id?: string
          lancamento_id?: string
          liberacoes_minimas?: number
          ordem?: number
          parcela_convenio?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_lancamento_meses_competencia_id_emenda_id_fkey"
            columns: ["competencia_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_competencias"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
        ]
      }
      emenda_lancamentos: {
        Row: {
          chave_idempotencia: string
          competencia_inicial: string
          created_at: string
          created_by: string
          emenda_id: string
          excluido_em: string | null
          excluido_por: string | null
          id: string
          parcela_inicial: number
          periodicidade: string
          solicitacao_id: string | null
          status: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          chave_idempotencia: string
          competencia_inicial: string
          created_at?: string
          created_by?: string
          emenda_id: string
          excluido_em?: string | null
          excluido_por?: string | null
          id?: string
          parcela_inicial: number
          periodicidade: string
          solicitacao_id?: string | null
          status?: string
          updated_at?: string
        }
        Update: {
          chave_idempotencia?: string
          competencia_inicial?: string
          created_at?: string
          created_by?: string
          emenda_id?: string
          excluido_em?: string | null
          excluido_por?: string | null
          id?: string
          parcela_inicial?: number
          periodicidade?: string
          solicitacao_id?: string | null
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: true
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: true
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: true
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: true
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["solicitacao_id"]
          },
        ]
      }
      emenda_liberacoes: {
        Row: {
          competencia_id: string
          data_liberacao: string
          emenda_id: string
          id: string
          lancamento_id: string
          link_sei: string
          numero_sei: string
          registrado_em: string
          registrado_por: string
          tipo: string
          valor: number
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          data_liberacao: string
          emenda_id: string
          id?: string
          lancamento_id: string
          link_sei: string
          numero_sei: string
          registrado_em?: string
          registrado_por?: string
          tipo: string
          valor: number
        }
        Update: {
          competencia_id?: string
          data_liberacao?: string
          emenda_id?: string
          id?: string
          lancamento_id?: string
          link_sei?: string
          numero_sei?: string
          registrado_em?: string
          registrado_por?: string
          tipo?: string
          valor?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_liberacoes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_liberacoes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_liberacoes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_liberacoes_lancamento_id_competencia_id_fkey"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_competencias_painel"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_liberacoes_lancamento_id_competencia_id_fkey"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamento_meses"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
        ]
      }
      emenda_ne_competencias: {
        Row: {
          atualizado_em: string
          atualizado_por: string | null
          competencia_id: string
          emenda_id: string
          id: string
          lancamento_id: string
          motivo_revisao: string | null
          registrado_em: string
          registrado_por: string
          solicitacao_id: string
          status: string
          valor_alocado: number
        }
        ComputedFields: never
        Insert: {
          atualizado_em?: string
          atualizado_por?: string | null
          competencia_id: string
          emenda_id: string
          id?: string
          lancamento_id: string
          motivo_revisao?: string | null
          registrado_em?: string
          registrado_por?: string
          solicitacao_id: string
          status?: string
          valor_alocado: number
        }
        Update: {
          atualizado_em?: string
          atualizado_por?: string | null
          competencia_id?: string
          emenda_id?: string
          id?: string
          lancamento_id?: string
          motivo_revisao?: string | null
          registrado_em?: string
          registrado_por?: string
          solicitacao_id?: string
          status?: string
          valor_alocado?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_ne_comp_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_lancamento_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_lancamento_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_lancamento_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_lancamento_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_mes_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_competencias_painel"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_mes_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamento_meses"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_ne_fk"
            columns: ["solicitacao_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_pagamento_ajustes: {
        Row: {
          chave_idempotencia: string
          comprovante_id: string
          data_documento: string
          data_evento: string
          emenda_id: string
          id: string
          link_sei: string
          motivo: string
          numero_sei: string
          parcela_id: string
          registrado_em: string
          registrado_por: string
          subempenho_id: string
          tipo: string
          valor: number
        }
        ComputedFields: never
        Insert: {
          chave_idempotencia: string
          comprovante_id: string
          data_documento: string
          data_evento: string
          emenda_id: string
          id?: string
          link_sei: string
          motivo: string
          numero_sei: string
          parcela_id: string
          registrado_em?: string
          registrado_por?: string
          subempenho_id: string
          tipo: string
          valor: number
        }
        Update: {
          chave_idempotencia?: string
          comprovante_id?: string
          data_documento?: string
          data_evento?: string
          emenda_id?: string
          id?: string
          link_sei?: string
          motivo?: string
          numero_sei?: string
          parcela_id?: string
          registrado_em?: string
          registrado_por?: string
          subempenho_id?: string
          tipo?: string
          valor?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_pag_ajuste_comp_fk"
            columns: ["comprovante_id", "emenda_id", "parcela_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_comprovantes"
            referencedColumns: ["id", "emenda_id", "parcela_id"]
          },
          {
            foreignKeyName: "emenda_pag_ajuste_parc_fk"
            columns: ["parcela_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_parcelas"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_pag_ajuste_parc_fk"
            columns: ["parcela_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_parcelas_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
        ]
      }
      emenda_pagamento_comprovantes: {
        Row: {
          chave_idempotencia: string
          data_documento: string
          data_pagamento: string
          emenda_id: string
          id: string
          link_sei: string
          numero_sei: string
          parcela_id: string
          registrado_em: string
          registrado_por: string
          subempenho_id: string
          valor_pago: number
        }
        ComputedFields: never
        Insert: {
          chave_idempotencia: string
          data_documento: string
          data_pagamento: string
          emenda_id: string
          id?: string
          link_sei: string
          numero_sei: string
          parcela_id: string
          registrado_em?: string
          registrado_por?: string
          subempenho_id: string
          valor_pago: number
        }
        Update: {
          chave_idempotencia?: string
          data_documento?: string
          data_pagamento?: string
          emenda_id?: string
          id?: string
          link_sei?: string
          numero_sei?: string
          parcela_id?: string
          registrado_em?: string
          registrado_por?: string
          subempenho_id?: string
          valor_pago?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_pag_comp_parcela_fk"
            columns: ["parcela_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_parcelas"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_pag_comp_parcela_fk"
            columns: ["parcela_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_parcelas_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
        ]
      }
      emenda_pagamento_conciliacoes: {
        Row: {
          chave_idempotencia: string
          data_evento: string
          emenda_id: string
          evento: string
          id: string
          link_sei: string
          motivo: string
          numero_sei: string
          registrado_em: string
          registrado_por: string
          sequencia: number
          subempenho_id: string
          valor_pago_liquido_snapshot: number
        }
        ComputedFields: never
        Insert: {
          chave_idempotencia: string
          data_evento: string
          emenda_id: string
          evento: string
          id?: string
          link_sei: string
          motivo: string
          numero_sei: string
          registrado_em?: string
          registrado_por?: string
          sequencia: number
          subempenho_id: string
          valor_pago_liquido_snapshot: number
        }
        Update: {
          chave_idempotencia?: string
          data_evento?: string
          emenda_id?: string
          evento?: string
          id?: string
          link_sei?: string
          motivo?: string
          numero_sei?: string
          registrado_em?: string
          registrado_por?: string
          sequencia?: number
          subempenho_id?: string
          valor_pago_liquido_snapshot?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_pag_conc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_l3b_recuperacao_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_pag_conc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_subempenhos_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_pag_conc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_pagamento_parcelas: {
        Row: {
          chave_idempotencia: string
          emenda_id: string
          id: string
          registrado_em: string
          registrado_por: string
          sequencia: number
          subempenho_id: string
        }
        ComputedFields: never
        Insert: {
          chave_idempotencia: string
          emenda_id: string
          id?: string
          registrado_em?: string
          registrado_por?: string
          sequencia: number
          subempenho_id: string
        }
        Update: {
          chave_idempotencia?: string
          emenda_id?: string
          id?: string
          registrado_em?: string
          registrado_por?: string
          sequencia?: number
          subempenho_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_pag_parc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_l3b_recuperacao_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_pag_parc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_subempenhos_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_pag_parc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_pagamento_programacoes: {
        Row: {
          chave_idempotencia: string
          data_documento: string
          data_prevista: string
          emenda_id: string
          id: string
          justificativa: string | null
          link_sei: string
          numero_sei: string
          parcela_id: string
          registrado_em: string
          registrado_por: string
          sequencia: number
          subempenho_id: string
          tipo: string
          valor_programado: number
        }
        ComputedFields: never
        Insert: {
          chave_idempotencia: string
          data_documento: string
          data_prevista: string
          emenda_id: string
          id?: string
          justificativa?: string | null
          link_sei: string
          numero_sei: string
          parcela_id: string
          registrado_em?: string
          registrado_por?: string
          sequencia: number
          subempenho_id: string
          tipo: string
          valor_programado: number
        }
        Update: {
          chave_idempotencia?: string
          data_documento?: string
          data_prevista?: string
          emenda_id?: string
          id?: string
          justificativa?: string | null
          link_sei?: string
          numero_sei?: string
          parcela_id?: string
          registrado_em?: string
          registrado_por?: string
          sequencia?: number
          subempenho_id?: string
          tipo?: string
          valor_programado?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_pag_prog_parcela_fk"
            columns: ["parcela_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_parcelas"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_pag_prog_parcela_fk"
            columns: ["parcela_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_parcelas_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
        ]
      }
      emenda_pagamento_retificacoes: {
        Row: {
          ajuste_id: string | null
          chave_idempotencia: string
          comprovante_id: string | null
          emenda_id: string
          id: string
          motivo: string
          nova_data_documento: string
          novo_link_sei: string
          novo_numero_sei: string
          parcela_id: string
          programacao_id: string | null
          registrado_em: string
          registrado_por: string
          subempenho_id: string
        }
        ComputedFields: never
        Insert: {
          ajuste_id?: string | null
          chave_idempotencia: string
          comprovante_id?: string | null
          emenda_id: string
          id?: string
          motivo: string
          nova_data_documento: string
          novo_link_sei: string
          novo_numero_sei: string
          parcela_id: string
          programacao_id?: string | null
          registrado_em?: string
          registrado_por?: string
          subempenho_id: string
        }
        Update: {
          ajuste_id?: string | null
          chave_idempotencia?: string
          comprovante_id?: string | null
          emenda_id?: string
          id?: string
          motivo?: string
          nova_data_documento?: string
          novo_link_sei?: string
          novo_numero_sei?: string
          parcela_id?: string
          programacao_id?: string | null
          registrado_em?: string
          registrado_por?: string
          subempenho_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_pag_ret_ajuste_fk"
            columns: ["ajuste_id", "emenda_id", "parcela_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_ajustes"
            referencedColumns: ["id", "emenda_id", "parcela_id"]
          },
          {
            foreignKeyName: "emenda_pag_ret_comp_fk"
            columns: ["comprovante_id", "emenda_id", "parcela_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_comprovantes"
            referencedColumns: ["id", "emenda_id", "parcela_id"]
          },
          {
            foreignKeyName: "emenda_pag_ret_parc_fk"
            columns: ["parcela_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_parcelas"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_pag_ret_parc_fk"
            columns: ["parcela_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_parcelas_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_pag_ret_prog_fk"
            columns: ["programacao_id", "emenda_id", "parcela_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_programacoes"
            referencedColumns: ["id", "emenda_id", "parcela_id"]
          },
        ]
      }
      emenda_pareceres_financeiros: {
        Row: {
          comentario: string
          desfecho: string
          emenda_id: string
          id: string
          lancamento_id: string
          ocorrido_em: string
          usuario_id: string
        }
        ComputedFields: never
        Insert: {
          comentario: string
          desfecho: string
          emenda_id: string
          id?: string
          lancamento_id: string
          ocorrido_em?: string
          usuario_id?: string
        }
        Update: {
          comentario?: string
          desfecho?: string
          emenda_id?: string
          id?: string
          lancamento_id?: string
          ocorrido_em?: string
          usuario_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_pareceres_financeiros_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_pareceres_financeiros_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_pareceres_financeiros_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_pareceres_financeiros_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_pareceres_financeiros_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_pareceres_financeiros_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_pareceres_financeiros_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
        ]
      }
      emenda_solicitacoes: {
        Row: {
          chave_idempotencia: string
          competencia_origem_id: string
          created_at: string
          created_by: string
          data_emissao: string | null
          data_solicitacao: string
          emenda_id: string
          exercicio_ne: number | null
          id: string
          link_sei_ne: string | null
          link_sei_solicitacao: string
          motivo_cancelamento: string | null
          numero_competencias: number
          numero_ne: string | null
          numero_sei_ne: string | null
          numero_sei_solicitacao: string
          periodicidade: string
          status: string
          updated_at: string
          valor_ne: number | null
          valor_solicitado: number
        }
        ComputedFields: never
        Insert: {
          chave_idempotencia: string
          competencia_origem_id: string
          created_at?: string
          created_by?: string
          data_emissao?: string | null
          data_solicitacao?: string
          emenda_id: string
          exercicio_ne?: number | null
          id?: string
          link_sei_ne?: string | null
          link_sei_solicitacao: string
          motivo_cancelamento?: string | null
          numero_competencias: number
          numero_ne?: string | null
          numero_sei_ne?: string | null
          numero_sei_solicitacao: string
          periodicidade: string
          status?: string
          updated_at?: string
          valor_ne?: number | null
          valor_solicitado: number
        }
        Update: {
          chave_idempotencia?: string
          competencia_origem_id?: string
          created_at?: string
          created_by?: string
          data_emissao?: string | null
          data_solicitacao?: string
          emenda_id?: string
          exercicio_ne?: number | null
          id?: string
          link_sei_ne?: string | null
          link_sei_solicitacao?: string
          motivo_cancelamento?: string | null
          numero_competencias?: number
          numero_ne?: string | null
          numero_sei_ne?: string | null
          numero_sei_solicitacao?: string
          periodicidade?: string
          status?: string
          updated_at?: string
          valor_ne?: number | null
          valor_solicitado?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_solicitacoes_competencia_origem_id_emenda_id_fkey"
            columns: ["competencia_origem_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_competencias"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_solicitacoes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_solicitacoes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_solicitacoes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_sub_matriz_institucional: {
        Row: {
          ativa: boolean
          homologada_em: string
          homologada_por: string
          id: string
          justificativa: string
          referencia_link_sei: string
          referencia_sei: string
          regras: NonNullable<Json>
          versao: number
        }
        ComputedFields: never
        Insert: {
          ativa?: boolean
          homologada_em?: string
          homologada_por: string
          id?: string
          justificativa: string
          referencia_link_sei: string
          referencia_sei: string
          regras: NonNullable<Json>
          versao: number
        }
        Update: {
          ativa?: boolean
          homologada_em?: string
          homologada_por?: string
          id?: string
          justificativa?: string
          referencia_link_sei?: string
          referencia_sei?: string
          regras?: NonNullable<Json>
          versao?: number
        }
        Relationships: []
      }
      emenda_subempenho_assinaturas: {
        Row: {
          cargo_signatario: string
          data_assinatura: string
          documento_id: string
          emenda_id: string
          grupo: string
          id: string
          link_sei: string
          numero_sei: string
          registrado_em: string
          registrado_por: string
          signatario_nome: string
          subempenho_id: string
        }
        ComputedFields: never
        Insert: {
          cargo_signatario: string
          data_assinatura: string
          documento_id: string
          emenda_id: string
          grupo: string
          id?: string
          link_sei: string
          numero_sei: string
          registrado_em?: string
          registrado_por?: string
          signatario_nome: string
          subempenho_id: string
        }
        Update: {
          cargo_signatario?: string
          data_assinatura?: string
          documento_id?: string
          emenda_id?: string
          grupo?: string
          id?: string
          link_sei?: string
          numero_sei?: string
          registrado_em?: string
          registrado_por?: string
          signatario_nome?: string
          subempenho_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_sub_ass_doc_fk"
            columns: ["documento_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_sub_ass_doc_fk"
            columns: ["documento_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
        ]
      }
      emenda_subempenho_cancelamentos: {
        Row: {
          data_documento: string
          emenda_id: string
          id: string
          link_sei: string
          motivo: string
          numero_sei: string
          registrado_em: string
          registrado_por: string
          snapshot_anterior: NonNullable<Json>
          subempenho_id: string
          substituicao_chave: string | null
          tipo: string
          valor_anterior: number
          valor_substituto: number | null
        }
        ComputedFields: never
        Insert: {
          data_documento: string
          emenda_id: string
          id: string
          link_sei: string
          motivo: string
          numero_sei: string
          registrado_em?: string
          registrado_por: string
          snapshot_anterior: NonNullable<Json>
          subempenho_id: string
          substituicao_chave?: string | null
          tipo: string
          valor_anterior: number
          valor_substituto?: number | null
        }
        Update: {
          data_documento?: string
          emenda_id?: string
          id?: string
          link_sei?: string
          motivo?: string
          numero_sei?: string
          registrado_em?: string
          registrado_por?: string
          snapshot_anterior?: NonNullable<Json>
          subempenho_id?: string
          substituicao_chave?: string | null
          tipo?: string
          valor_anterior?: number
          valor_substituto?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_subempenho_cancelament_emenda_id_substituicao_chave_fkey"
            columns: ["emenda_id", "substituicao_chave"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["emenda_id", "chave_idempotencia"]
          },
          {
            foreignKeyName: "emenda_subempenho_cancelamentos_subempenho_id_emenda_id_fkey"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_l3b_recuperacao_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_cancelamentos_subempenho_id_emenda_id_fkey"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_subempenhos_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_cancelamentos_subempenho_id_emenda_id_fkey"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_subempenho_conclusoes: {
        Row: {
          concluido_em: string
          concluido_por: string
          documento_id: string
          emenda_id: string
          id: string
          status_resultante: string
          subempenho_id: string
        }
        ComputedFields: never
        Insert: {
          concluido_em?: string
          concluido_por?: string
          documento_id: string
          emenda_id: string
          id?: string
          status_resultante: string
          subempenho_id: string
        }
        Update: {
          concluido_em?: string
          concluido_por?: string
          documento_id?: string
          emenda_id?: string
          id?: string
          status_resultante?: string
          subempenho_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_sub_concl_doc_fk"
            columns: ["documento_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_sub_concl_doc_fk"
            columns: ["documento_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
        ]
      }
      emenda_subempenho_documentos: {
        Row: {
          atualizado_em: string
          data_documento: string
          emenda_id: string
          id: string
          link_sei: string
          numero_sei: string
          politica_id: string | null
          registrado_em: string
          registrado_por: string
          subempenho_id: string
          tipo: string
          valor_documentado: number | null
        }
        ComputedFields: never
        Insert: {
          atualizado_em?: string
          data_documento: string
          emenda_id: string
          id?: string
          link_sei: string
          numero_sei: string
          politica_id?: string | null
          registrado_em?: string
          registrado_por?: string
          subempenho_id: string
          tipo: string
          valor_documentado?: number | null
        }
        Update: {
          atualizado_em?: string
          data_documento?: string
          emenda_id?: string
          id?: string
          link_sei?: string
          numero_sei?: string
          politica_id?: string | null
          registrado_em?: string
          registrado_por?: string
          subempenho_id?: string
          tipo?: string
          valor_documentado?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_sub_doc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_l3b_recuperacao_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_doc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_subempenhos_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_doc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_documento_politica_fk"
            columns: ["politica_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_matrizes"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_subempenho_encaminhamentos: {
        Row: {
          confirmado_em: string
          confirmado_por: string
          data_encaminhamento: string
          destino: string
          documento_id: string
          emenda_id: string
          id: string
          link_sei: string
          numero_sei: string
          subempenho_id: string
        }
        ComputedFields: never
        Insert: {
          confirmado_em?: string
          confirmado_por?: string
          data_encaminhamento: string
          destino: string
          documento_id: string
          emenda_id: string
          id?: string
          link_sei: string
          numero_sei: string
          subempenho_id: string
        }
        Update: {
          confirmado_em?: string
          confirmado_por?: string
          data_encaminhamento?: string
          destino?: string
          documento_id?: string
          emenda_id?: string
          id?: string
          link_sei?: string
          numero_sei?: string
          subempenho_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "emenda_sub_env_doc_fk"
            columns: ["documento_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_sub_env_doc_fk"
            columns: ["documento_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
        ]
      }
      emenda_subempenho_matrizes: {
        Row: {
          ativa: boolean
          destino_encaminhamento: string | null
          emenda_id: string
          exige_encaminhamento: boolean
          grupos_obrigatorios: string[]
          grupos_opcionais: string[]
          homologada_em: string
          homologada_por: string
          id: string
          justificativa: string
          politica_institucional_id: string | null
          referencia_link_sei: string
          referencia_sei: string
          tipo: string
          versao: number
        }
        ComputedFields: never
        Insert: {
          ativa?: boolean
          destino_encaminhamento?: string | null
          emenda_id: string
          exige_encaminhamento: boolean
          grupos_obrigatorios: string[]
          grupos_opcionais?: string[]
          homologada_em?: string
          homologada_por?: string
          id?: string
          justificativa: string
          politica_institucional_id?: string | null
          referencia_link_sei: string
          referencia_sei: string
          tipo: string
          versao: number
        }
        Update: {
          ativa?: boolean
          destino_encaminhamento?: string | null
          emenda_id?: string
          exige_encaminhamento?: boolean
          grupos_obrigatorios?: string[]
          grupos_opcionais?: string[]
          homologada_em?: string
          homologada_por?: string
          id?: string
          justificativa?: string
          politica_institucional_id?: string | null
          referencia_link_sei?: string
          referencia_sei?: string
          tipo?: string
          versao?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_subempenho_matrizes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_matrizes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_subempenho_matrizes_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_subempenho_matrizes_politica_institucional_id_fkey"
            columns: ["politica_institucional_id"]
            isOneToOne: false
            referencedRelation: "emenda_sub_matriz_institucional"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_subempenho_rascunhos: {
        Row: {
          atualizado_em: string
          atualizado_por: string
          campos: NonNullable<Json>
          emenda_id: string
          subempenho_id: string
          tipo: string
          versao: number
        }
        ComputedFields: never
        Insert: {
          atualizado_em?: string
          atualizado_por: string
          campos: NonNullable<Json>
          emenda_id: string
          subempenho_id: string
          tipo: string
          versao: number
        }
        Update: {
          atualizado_em?: string
          atualizado_por?: string
          campos?: NonNullable<Json>
          emenda_id?: string
          subempenho_id?: string
          tipo?: string
          versao?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_subempenho_rascunhos_subempenho_id_emenda_id_fkey"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_l3b_recuperacao_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_rascunhos_subempenho_id_emenda_id_fkey"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_subempenhos_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_rascunhos_subempenho_id_emenda_id_fkey"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_subempenho_retificacoes: {
        Row: {
          anterior_id: string | null
          data_documento_conferida: string
          documento_id: string
          emenda_id: string
          id: string
          link_anterior: string
          link_novo: string
          motivo: string
          numero_sei_conferido: string
          registrado_em: string
          registrado_por: string
          subempenho_id: string
          versao: number
        }
        ComputedFields: never
        Insert: {
          anterior_id?: string | null
          data_documento_conferida: string
          documento_id: string
          emenda_id: string
          id: string
          link_anterior: string
          link_novo: string
          motivo: string
          numero_sei_conferido: string
          registrado_em?: string
          registrado_por: string
          subempenho_id: string
          versao: number
        }
        Update: {
          anterior_id?: string | null
          data_documento_conferida?: string
          documento_id?: string
          emenda_id?: string
          id?: string
          link_anterior?: string
          link_novo?: string
          motivo?: string
          numero_sei_conferido?: string
          registrado_em?: string
          registrado_por?: string
          subempenho_id?: string
          versao?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_l1_doc_fk"
            columns: ["documento_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_l1_doc_fk"
            columns: ["documento_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_retificacoes_anterior_id_fkey"
            columns: ["anterior_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_retificacoes"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_subempenho_revisoes: {
        Row: {
          conclusao_anterior_id: string | null
          documento_anterior_id: string
          documento_novo_id: string
          emenda_id: string
          id: string
          motivo: string
          referencia_link: string
          referencia_sei: string
          registrado_em: string
          registrado_por: string
          snapshot_anterior: NonNullable<Json>
          subempenho_id: string
          tipo: string
          versao: number
        }
        ComputedFields: never
        Insert: {
          conclusao_anterior_id?: string | null
          documento_anterior_id: string
          documento_novo_id: string
          emenda_id: string
          id: string
          motivo: string
          referencia_link: string
          referencia_sei: string
          registrado_em?: string
          registrado_por: string
          snapshot_anterior: NonNullable<Json>
          subempenho_id: string
          tipo: string
          versao: number
        }
        Update: {
          conclusao_anterior_id?: string | null
          documento_anterior_id?: string
          documento_novo_id?: string
          emenda_id?: string
          id?: string
          motivo?: string
          referencia_link?: string
          referencia_sei?: string
          registrado_em?: string
          registrado_por?: string
          snapshot_anterior?: NonNullable<Json>
          subempenho_id?: string
          tipo?: string
          versao?: number
        }
        Relationships: [
          {
            foreignKeyName: "emenda_subempenho_revisoes_conclusao_anterior_id_fkey"
            columns: ["conclusao_anterior_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_conclusoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_subempenho_revisoes_conclusao_anterior_id_fkey"
            columns: ["conclusao_anterior_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos_painel"
            referencedColumns: ["conclusao_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_revisoes_documento_anterior_id_emenda_id_fkey"
            columns: ["documento_anterior_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_revisoes_documento_anterior_id_emenda_id_fkey"
            columns: ["documento_anterior_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_revisoes_documento_novo_id_emenda_id_sub_fkey"
            columns: ["documento_novo_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_revisoes_documento_novo_id_emenda_id_sub_fkey"
            columns: ["documento_novo_id", "emenda_id", "subempenho_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_documentos_painel"
            referencedColumns: ["id", "emenda_id", "subempenho_id"]
          },
        ]
      }
      emenda_subempenhos: {
        Row: {
          atualizado_em: string
          chave_idempotencia: string
          competencia_id: string
          emenda_id: string
          id: string
          lancamento_id: string
          motivo_cancelamento: string | null
          registrado_em: string
          registrado_por: string
          sequencia: number
          solicitacao_id: string
          status: string
          valor_solicitado: number
          valor_subempenhado: number | null
        }
        ComputedFields: never
        Insert: {
          atualizado_em?: string
          chave_idempotencia: string
          competencia_id: string
          emenda_id: string
          id?: string
          lancamento_id: string
          motivo_cancelamento?: string | null
          registrado_em?: string
          registrado_por?: string
          sequencia: number
          solicitacao_id: string
          status?: string
          valor_solicitado: number
          valor_subempenhado?: number | null
        }
        Update: {
          atualizado_em?: string
          chave_idempotencia?: string
          competencia_id?: string
          emenda_id?: string
          id?: string
          lancamento_id?: string
          motivo_cancelamento?: string | null
          registrado_em?: string
          registrado_por?: string
          sequencia?: number
          solicitacao_id?: string
          status?: string
          valor_solicitado?: number
          valor_subempenhado?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_sub_competencia_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_competencias_painel"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_sub_competencia_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamento_meses"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_sub_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_sub_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_ne_fk"
            columns: ["solicitacao_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emendas: {
        Row: {
          autoria_parlamentar: string
          competencia_inicial: string | null
          convenio_id: string | null
          created_at: string
          created_by: string
          data_publicacao: string | null
          descricao: string
          excluida_em: string | null
          excluida_por: string | null
          exercicio: number
          exige_atesto: boolean
          finalidade: string
          id: string
          modalidade: string
          numero: string
          numero_portaria_municipal: string | null
          numero_proposta: string | null
          objeto: string
          observacoes: string
          origem_recurso: string
          periodicidade_padrao: string
          portaria_municipal_link_sei: string | null
          portaria_municipal_numero_sei: string | null
          prazo_execucao_dias: number | null
          prestador_id: string
          processo_sei_link: string | null
          processo_sei_numero: string | null
          responsavel_id: string | null
          situacao: string
          termo_aditivo_id: string | null
          updated_at: string
          valor_autorizado_inicial: number
          valor_rendimento: number
        }
        ComputedFields: never
        Insert: {
          autoria_parlamentar: string
          competencia_inicial?: string | null
          convenio_id?: string | null
          created_at?: string
          created_by?: string
          data_publicacao?: string | null
          descricao?: string
          excluida_em?: string | null
          excluida_por?: string | null
          exercicio: number
          exige_atesto?: boolean
          finalidade?: string
          id?: string
          modalidade: string
          numero: string
          numero_portaria_municipal?: string | null
          numero_proposta?: string | null
          objeto: string
          observacoes?: string
          origem_recurso: string
          periodicidade_padrao?: string
          portaria_municipal_link_sei?: string | null
          portaria_municipal_numero_sei?: string | null
          prazo_execucao_dias?: number | null
          prestador_id: string
          processo_sei_link?: string | null
          processo_sei_numero?: string | null
          responsavel_id?: string | null
          situacao?: string
          termo_aditivo_id?: string | null
          updated_at?: string
          valor_autorizado_inicial: number
          valor_rendimento?: number
        }
        Update: {
          autoria_parlamentar?: string
          competencia_inicial?: string | null
          convenio_id?: string | null
          created_at?: string
          created_by?: string
          data_publicacao?: string | null
          descricao?: string
          excluida_em?: string | null
          excluida_por?: string | null
          exercicio?: number
          exige_atesto?: boolean
          finalidade?: string
          id?: string
          modalidade?: string
          numero?: string
          numero_portaria_municipal?: string | null
          numero_proposta?: string | null
          objeto?: string
          observacoes?: string
          origem_recurso?: string
          periodicidade_padrao?: string
          portaria_municipal_link_sei?: string | null
          portaria_municipal_numero_sei?: string | null
          prazo_execucao_dias?: number | null
          prestador_id?: string
          processo_sei_link?: string | null
          processo_sei_numero?: string | null
          responsavel_id?: string | null
          situacao?: string
          termo_aditivo_id?: string | null
          updated_at?: string
          valor_autorizado_inicial?: number
          valor_rendimento?: number
        }
        Relationships: [
          {
            foreignKeyName: "emendas_convenio_id_fkey"
            columns: ["convenio_id"]
            isOneToOne: false
            referencedRelation: "convenios"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emendas_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emendas_termo_aditivo_id_fkey"
            columns: ["termo_aditivo_id"]
            isOneToOne: false
            referencedRelation: "termos_aditivos"
            referencedColumns: ["id"]
          },
        ]
      }
      historico_logs: {
        Row: {
          acao: string
          convenio_id: string | null
          data_hora: string
          detalhes: Json | null
          id: string
          lancamento_id: string | null
          piso_competencia_id: string | null
          pvh_competencia_id: string | null
          usuario_id: string | null
          usuario_nome: string | null
        }
        ComputedFields: never
        Insert: {
          acao: string
          convenio_id?: string | null
          data_hora?: string
          detalhes?: Json | null
          id?: string
          lancamento_id?: string | null
          piso_competencia_id?: string | null
          pvh_competencia_id?: string | null
          usuario_id?: string | null
          usuario_nome?: string | null
        }
        Update: {
          acao?: string
          convenio_id?: string | null
          data_hora?: string
          detalhes?: Json | null
          id?: string
          lancamento_id?: string | null
          piso_competencia_id?: string | null
          pvh_competencia_id?: string | null
          usuario_id?: string | null
          usuario_nome?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "historico_logs_convenio_id_fkey"
            columns: ["convenio_id"]
            isOneToOne: false
            referencedRelation: "convenios"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "historico_logs_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "historico_logs_pvh_competencia_id_fkey"
            columns: ["pvh_competencia_id"]
            isOneToOne: false
            referencedRelation: "pvh_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      lancamento_marco_tempo: {
        Row: {
          id: string
          lancamento_id: string
          marco: string
          ocorrido_em: string
        }
        ComputedFields: never
        Insert: {
          id?: string
          lancamento_id: string
          marco: string
          ocorrido_em?: string
        }
        Update: {
          id?: string
          lancamento_id?: string
          marco?: string
          ocorrido_em?: string
        }
        Relationships: [
          {
            foreignKeyName: "lancamento_marco_tempo_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
        ]
      }
      lancamentos_atesto_origem_historica: {
        Row: {
          escolha_pendente_original: boolean | null
          lancamento_id: string
          origem_original: string | null
          registrado_em: string
          valor_automatico_original: number | null
          valor_efetivo_original: number | null
          valor_manual_original: number | null
        }
        ComputedFields: never
        Insert: {
          escolha_pendente_original?: boolean | null
          lancamento_id: string
          origem_original?: string | null
          registrado_em?: string
          valor_automatico_original?: number | null
          valor_efetivo_original?: number | null
          valor_manual_original?: number | null
        }
        Update: {
          escolha_pendente_original?: boolean | null
          lancamento_id?: string
          origem_original?: string | null
          registrado_em?: string
          valor_automatico_original?: number | null
          valor_efetivo_original?: number | null
          valor_manual_original?: number | null
        }
        Relationships: []
      }
      lancamentos_pagamento: {
        Row: {
          aviso_enc_sefaz: boolean
          certidoes_ok: boolean
          competencia: string | null
          concluido: boolean
          convenio_id: string | null
          created_at: string
          created_by: string | null
          data_limite: string | null
          data_pagamento: string | null
          descricao: string | null
          dotacao_orcamentaria: string | null
          ec_escolha_pendente: boolean
          em_bloco_revisao: boolean
          etapa_atual: Database["public"]["Enums"]["etapa_processo"]
          fonte_pagamento: string | null
          id: string
          justificativa_teto: string | null
          link_anulacao_sei: string | null
          link_aviso_liquidacao_sei: string | null
          link_certidoes_sei: string | null
          link_comprovante_pagamento_sei: string | null
          link_empenho_sei: string | null
          link_memorando_sei: string | null
          link_minuta_sei: string | null
          link_portaria_sei: string | null
          link_programacao_pagamento_sei: string | null
          link_relatorio_analise_sei: string | null
          link_relatorio_tecnico_sei: string | null
          link_solicitacao_anulacao: string | null
          link_solicitacao_liberacao_sei: string | null
          link_solicitacao_liquidacao_sei: string | null
          link_solicitacao_sei: string | null
          link_subempenho_sei: string | null
          mes_pagamento_previsto: string | null
          minuta_enc_ses: boolean
          numero_empenho: string | null
          numero_sei_anulacao: string | null
          numero_sei_aviso_liquidacao: string | null
          numero_sei_certidoes: string | null
          numero_sei_comprovante_pagamento: string | null
          numero_sei_empenho: string | null
          numero_sei_memorando: string | null
          numero_sei_minuta: string | null
          numero_sei_portaria: string | null
          numero_sei_programacao_pagamento: string | null
          numero_sei_relatorio_analise: string | null
          numero_sei_relatorio_tecnico: string | null
          numero_sei_solicitacao: string | null
          numero_sei_solicitacao_anulacao: string | null
          numero_sei_solicitacao_liberacao: string | null
          numero_sei_solicitacao_liquidacao: string | null
          numero_sei_subempenho: string | null
          origem_valor_atestado: string
          parcela: string | null
          parcelas_competencia: Json | null
          parent_id: string | null
          prestador_id: string | null
          reaberto: boolean
          relatorio_analise_ok: boolean
          relatorio_tecnico_ok: boolean
          responsavel_atual: string
          revisao_aprovada: boolean | null
          revisao_obs: string | null
          revisao_status: string
          sefaz_etapa1_em: string | null
          sefaz_etapa4_em: string | null
          sefaz_etapa5_em: string | null
          status_aco: Database["public"]["Enums"]["status_aco"]
          termo_aditivo: string | null
          termo_aditivo_id: string | null
          updated_at: string
          valor_anulado: number | null
          valor_atestado: number | null
          valor_atestado_automatico: number | null
          valor_atestado_manual: number | null
          valor_empenho_liquido: number | null
          valor_liquidado: number | null
          valor_solicitado: number | null
        }
        ComputedFields: never
        Insert: {
          aviso_enc_sefaz?: boolean
          certidoes_ok?: boolean
          competencia?: string | null
          concluido?: boolean
          convenio_id?: string | null
          created_at?: string
          created_by?: string | null
          data_limite?: string | null
          data_pagamento?: string | null
          descricao?: string | null
          dotacao_orcamentaria?: string | null
          ec_escolha_pendente?: boolean
          em_bloco_revisao?: boolean
          etapa_atual?: Database["public"]["Enums"]["etapa_processo"]
          fonte_pagamento?: string | null
          id?: string
          justificativa_teto?: string | null
          link_anulacao_sei?: string | null
          link_aviso_liquidacao_sei?: string | null
          link_certidoes_sei?: string | null
          link_comprovante_pagamento_sei?: string | null
          link_empenho_sei?: string | null
          link_memorando_sei?: string | null
          link_minuta_sei?: string | null
          link_portaria_sei?: string | null
          link_programacao_pagamento_sei?: string | null
          link_relatorio_analise_sei?: string | null
          link_relatorio_tecnico_sei?: string | null
          link_solicitacao_anulacao?: string | null
          link_solicitacao_liberacao_sei?: string | null
          link_solicitacao_liquidacao_sei?: string | null
          link_solicitacao_sei?: string | null
          link_subempenho_sei?: string | null
          mes_pagamento_previsto?: string | null
          minuta_enc_ses?: boolean
          numero_empenho?: string | null
          numero_sei_anulacao?: string | null
          numero_sei_aviso_liquidacao?: string | null
          numero_sei_certidoes?: string | null
          numero_sei_comprovante_pagamento?: string | null
          numero_sei_empenho?: string | null
          numero_sei_memorando?: string | null
          numero_sei_minuta?: string | null
          numero_sei_portaria?: string | null
          numero_sei_programacao_pagamento?: string | null
          numero_sei_relatorio_analise?: string | null
          numero_sei_relatorio_tecnico?: string | null
          numero_sei_solicitacao?: string | null
          numero_sei_solicitacao_anulacao?: string | null
          numero_sei_solicitacao_liberacao?: string | null
          numero_sei_solicitacao_liquidacao?: string | null
          numero_sei_subempenho?: string | null
          origem_valor_atestado?: string
          parcela?: string | null
          parcelas_competencia?: Json | null
          parent_id?: string | null
          prestador_id?: string | null
          reaberto?: boolean
          relatorio_analise_ok?: boolean
          relatorio_tecnico_ok?: boolean
          responsavel_atual?: string
          revisao_aprovada?: boolean | null
          revisao_obs?: string | null
          revisao_status?: string
          sefaz_etapa1_em?: string | null
          sefaz_etapa4_em?: string | null
          sefaz_etapa5_em?: string | null
          status_aco?: Database["public"]["Enums"]["status_aco"]
          termo_aditivo?: string | null
          termo_aditivo_id?: string | null
          updated_at?: string
          valor_anulado?: never
          valor_atestado?: number | null
          valor_atestado_automatico?: number | null
          valor_atestado_manual?: number | null
          valor_empenho_liquido?: number | null
          valor_liquidado?: number | null
          valor_solicitado?: number | null
        }
        Update: {
          aviso_enc_sefaz?: boolean
          certidoes_ok?: boolean
          competencia?: string | null
          concluido?: boolean
          convenio_id?: string | null
          created_at?: string
          created_by?: string | null
          data_limite?: string | null
          data_pagamento?: string | null
          descricao?: string | null
          dotacao_orcamentaria?: string | null
          ec_escolha_pendente?: boolean
          em_bloco_revisao?: boolean
          etapa_atual?: Database["public"]["Enums"]["etapa_processo"]
          fonte_pagamento?: string | null
          id?: string
          justificativa_teto?: string | null
          link_anulacao_sei?: string | null
          link_aviso_liquidacao_sei?: string | null
          link_certidoes_sei?: string | null
          link_comprovante_pagamento_sei?: string | null
          link_empenho_sei?: string | null
          link_memorando_sei?: string | null
          link_minuta_sei?: string | null
          link_portaria_sei?: string | null
          link_programacao_pagamento_sei?: string | null
          link_relatorio_analise_sei?: string | null
          link_relatorio_tecnico_sei?: string | null
          link_solicitacao_anulacao?: string | null
          link_solicitacao_liberacao_sei?: string | null
          link_solicitacao_liquidacao_sei?: string | null
          link_solicitacao_sei?: string | null
          link_subempenho_sei?: string | null
          mes_pagamento_previsto?: string | null
          minuta_enc_ses?: boolean
          numero_empenho?: string | null
          numero_sei_anulacao?: string | null
          numero_sei_aviso_liquidacao?: string | null
          numero_sei_certidoes?: string | null
          numero_sei_comprovante_pagamento?: string | null
          numero_sei_empenho?: string | null
          numero_sei_memorando?: string | null
          numero_sei_minuta?: string | null
          numero_sei_portaria?: string | null
          numero_sei_programacao_pagamento?: string | null
          numero_sei_relatorio_analise?: string | null
          numero_sei_relatorio_tecnico?: string | null
          numero_sei_solicitacao?: string | null
          numero_sei_solicitacao_anulacao?: string | null
          numero_sei_solicitacao_liberacao?: string | null
          numero_sei_solicitacao_liquidacao?: string | null
          numero_sei_subempenho?: string | null
          origem_valor_atestado?: string
          parcela?: string | null
          parcelas_competencia?: Json | null
          parent_id?: string | null
          prestador_id?: string | null
          reaberto?: boolean
          relatorio_analise_ok?: boolean
          relatorio_tecnico_ok?: boolean
          responsavel_atual?: string
          revisao_aprovada?: boolean | null
          revisao_obs?: string | null
          revisao_status?: string
          sefaz_etapa1_em?: string | null
          sefaz_etapa4_em?: string | null
          sefaz_etapa5_em?: string | null
          status_aco?: Database["public"]["Enums"]["status_aco"]
          termo_aditivo?: string | null
          termo_aditivo_id?: string | null
          updated_at?: string
          valor_anulado?: never
          valor_atestado?: number | null
          valor_atestado_automatico?: number | null
          valor_atestado_manual?: number | null
          valor_empenho_liquido?: number | null
          valor_liquidado?: number | null
          valor_solicitado?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "lancamentos_pagamento_convenio_id_fkey"
            columns: ["convenio_id"]
            isOneToOne: false
            referencedRelation: "convenios"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "lancamentos_pagamento_parent_id_fkey"
            columns: ["parent_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "lancamentos_pagamento_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "lancamentos_pagamento_termo_aditivo_id_fkey"
            columns: ["termo_aditivo_id"]
            isOneToOne: false
            referencedRelation: "termos_aditivos"
            referencedColumns: ["id"]
          },
        ]
      }
      logs_acesso: {
        Row: {
          acao: string
          created_at: string
          detalhe: string | null
          id: string
          rota: string | null
          user_agent: string | null
          user_id: string | null
          usuario_email: string | null
          usuario_nome: string | null
        }
        ComputedFields: never
        Insert: {
          acao: string
          created_at?: string
          detalhe?: string | null
          id?: string
          rota?: string | null
          user_agent?: string | null
          user_id?: string | null
          usuario_email?: string | null
          usuario_nome?: string | null
        }
        Update: {
          acao?: string
          created_at?: string
          detalhe?: string | null
          id?: string
          rota?: string | null
          user_agent?: string | null
          user_id?: string | null
          usuario_email?: string | null
          usuario_nome?: string | null
        }
        Relationships: []
      }
      notas_comentarios: {
        Row: {
          data_hora: string
          id: string
          lancamento_id: string
          mensagem: string
          setor: string | null
          usuario_id: string | null
          usuario_nome: string | null
        }
        ComputedFields: never
        Insert: {
          data_hora?: string
          id?: string
          lancamento_id: string
          mensagem: string
          setor?: string | null
          usuario_id?: string | null
          usuario_nome?: string | null
        }
        Update: {
          data_hora?: string
          id?: string
          lancamento_id?: string
          mensagem?: string
          setor?: string | null
          usuario_id?: string | null
          usuario_nome?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "notas_comentarios_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
        ]
      }
      notificacoes: {
        Row: {
          created_at: string
          id: string
          lancamento_id: string | null
          lida: boolean
          mensagem: string | null
          piso_competencia_id: string | null
          tipo: string | null
          titulo: string
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: string
          lancamento_id?: string | null
          lida?: boolean
          mensagem?: string | null
          piso_competencia_id?: string | null
          tipo?: string | null
          titulo: string
          user_id: string
        }
        Update: {
          created_at?: string
          id?: string
          lancamento_id?: string | null
          lida?: boolean
          mensagem?: string | null
          piso_competencia_id?: string | null
          tipo?: string | null
          titulo?: string
          user_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "notificacoes_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "notificacoes_piso_competencia_id_fkey"
            columns: ["piso_competencia_id"]
            isOneToOne: false
            referencedRelation: "piso_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      notificacoes_log: {
        Row: {
          assunto: string | null
          data_envio: string
          destinatario: string | null
          id: string
          lancamento_id: string | null
          mensagem: string | null
          tipo: string
        }
        ComputedFields: never
        Insert: {
          assunto?: string | null
          data_envio?: string
          destinatario?: string | null
          id?: string
          lancamento_id?: string | null
          mensagem?: string | null
          tipo: string
        }
        Update: {
          assunto?: string | null
          data_envio?: string
          destinatario?: string | null
          id?: string
          lancamento_id?: string | null
          mensagem?: string | null
          tipo?: string
        }
        Relationships: [
          {
            foreignKeyName: "notificacoes_log_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_afc_conciliacoes: {
        Row: {
          autorizacao_saldo_anterior: Json | null
          atualizado_por: string | null
          autorizacao_excecao_link: string | null
          autorizacao_excecao_sei: string | null
          competencia_id: string
          confirmada_em: string | null
          confirmada_por: string | null
          conta_id: string | null
          created_at: string
          id: string
          justificativa: string | null
          responsavel_excecao: string | null
          revisao_data: string | null
          revisao_decisao: string | null
          revisao_justificativa: string | null
          revisao_oficio: string | null
          revisao_protocolo: string | null
          revisao_situacao: string
          situacao: string
          updated_at: string
          valor_reservado: number
        }
        ComputedFields: never
        Insert: {
          autorizacao_saldo_anterior?: Json | null
          atualizado_por?: string | null
          autorizacao_excecao_link?: string | null
          autorizacao_excecao_sei?: string | null
          competencia_id: string
          confirmada_em?: string | null
          confirmada_por?: string | null
          conta_id?: string | null
          created_at?: string
          id?: string
          justificativa?: string | null
          responsavel_excecao?: string | null
          revisao_data?: string | null
          revisao_decisao?: string | null
          revisao_justificativa?: string | null
          revisao_oficio?: string | null
          revisao_protocolo?: string | null
          revisao_situacao?: string
          situacao?: string
          updated_at?: string
          valor_reservado?: number
        }
        Update: {
          autorizacao_saldo_anterior?: Json | null
          atualizado_por?: string | null
          autorizacao_excecao_link?: string | null
          autorizacao_excecao_sei?: string | null
          competencia_id?: string
          confirmada_em?: string | null
          confirmada_por?: string | null
          conta_id?: string | null
          created_at?: string
          id?: string
          justificativa?: string | null
          responsavel_excecao?: string | null
          revisao_data?: string | null
          revisao_decisao?: string | null
          revisao_justificativa?: string | null
          revisao_oficio?: string | null
          revisao_protocolo?: string | null
          revisao_situacao?: string
          situacao?: string
          updated_at?: string
          valor_reservado?: number
        }
        Relationships: [
          {
            foreignKeyName: "piso_afc_conciliacoes_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: true
            referencedRelation: "piso_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_afc_conciliacoes_conta_id_fkey"
            columns: ["conta_id"]
            isOneToOne: false
            referencedRelation: "piso_afc_contas_fms"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_afc_contas_fms: {
        Row: {
          atualizado_por: string | null
          compromissos_preexistentes: number | null
          created_at: string
          data_saldo: string | null
          documento_link: string | null
          documento_sei: string | null
          id: string
          identificacao: string
          observacao: string | null
          saldo_bancario: number | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          atualizado_por?: string | null
          compromissos_preexistentes?: number | null
          created_at?: string
          data_saldo?: string | null
          documento_link?: string | null
          documento_sei?: string | null
          id?: string
          identificacao: string
          observacao?: string | null
          saldo_bancario?: number | null
          updated_at?: string
        }
        Update: {
          atualizado_por?: string | null
          compromissos_preexistentes?: number | null
          created_at?: string
          data_saldo?: string | null
          documento_link?: string | null
          documento_sei?: string | null
          id?: string
          identificacao?: string
          observacao?: string | null
          saldo_bancario?: number | null
          updated_at?: string
        }
        Relationships: []
      }
      piso_arquivos: {
        Row: {
          categoria: string
          competencia_id: string
          documento_id: string | null
          enviado_em: string
          enviado_por: string | null
          enviado_por_nome: string | null
          id: string
          mime: string | null
          nome_original: string
          participante_id: string | null
          sha256: string | null
          storage_path: string
          tamanho: number | null
        }
        ComputedFields: never
        Insert: {
          categoria: string
          competencia_id: string
          documento_id?: string | null
          enviado_em?: string
          enviado_por?: string | null
          enviado_por_nome?: string | null
          id?: string
          mime?: string | null
          nome_original: string
          participante_id?: string | null
          sha256?: string | null
          storage_path: string
          tamanho?: number | null
        }
        Update: {
          categoria?: string
          competencia_id?: string
          documento_id?: string | null
          enviado_em?: string
          enviado_por?: string | null
          enviado_por_nome?: string | null
          id?: string
          mime?: string | null
          nome_original?: string
          participante_id?: string | null
          sha256?: string | null
          storage_path?: string
          tamanho?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "piso_arquivos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "piso_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_arquivos_documento_id_fkey"
            columns: ["documento_id"]
            isOneToOne: false
            referencedRelation: "piso_documentos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_arquivos_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: false
            referencedRelation: "piso_participantes"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_assinatura_matriz: {
        Row: {
          cargos: string[]
          created_at: string
          id: string
          label: string
          manual: boolean
          opcional: boolean
          ordem: number
          qualquer: boolean
          slot_key: string
          tipo_documento: string
        }
        ComputedFields: never
        Insert: {
          cargos?: string[]
          created_at?: string
          id?: string
          label: string
          manual?: boolean
          opcional?: boolean
          ordem?: number
          qualquer?: boolean
          slot_key: string
          tipo_documento: string
        }
        Update: {
          cargos?: string[]
          created_at?: string
          id?: string
          label?: string
          manual?: boolean
          opcional?: boolean
          ordem?: number
          qualquer?: boolean
          slot_key?: string
          tipo_documento?: string
        }
        Relationships: []
      }
      piso_competencias: {
        Row: {
          acerto_contas: number | null
          acerto_identificacao: string | null
          competencia: string
          conciliacao_excecao_em: string | null
          conciliacao_excecao_por: string | null
          conclusao_ocorrencia: string | null
          created_at: string
          created_by: string | null
          credito_fms_data: string | null
          credito_fms_link: string | null
          credito_fms_numero_sei: string | null
          credito_fms_referencia: string | null
          credito_fms_valor: number | null
          desconto_identificacao: string | null
          desconto_saldo: number | null
          encerrada_em: string | null
          encerrada_por: string | null
          etapas_concluidas: NonNullable<Json>
          etapas_reconferir: number[]
          exercicio_referencia: number
          fonte_recurso_atual: string | null
          fonte_saldo_afc: string | null
          id: string
          investsus_auditoria: NonNullable<Json>
          investsus_carga_em: string | null
          investsus_confirmacao_em: string | null
          investsus_ocorrencia: string | null
          investsus_resumo: Json | null
          justificativa_conciliacao: string | null
          justificativa_credito: string | null
          link_processo_sei: string | null
          municipal_config: NonNullable<Json>
          observacao: string | null
          manifestacao_financeira_afc: Json | null
          portaria_conferencia: Json | null
          portaria_gm_data_ato: string | null
          portaria_gm_data_publicacao: string | null
          portaria_gm_edicao: string | null
          portaria_gm_numero: string | null
          portaria_gm_pagina: string | null
          portaria_gm_secao: string | null
          portaria_gm_url_dou: string | null
          prestacao_aprovada_em: string | null
          prestacao_observacao: string | null
          prestacao_prazo: string | null
          prestacao_recebida_em: string | null
          prestacao_status: string
          processo_sei: string | null
          relatorio_gerado_em: string | null
          saldo_afc_anterior: number | null
          status: string
          tipo_parcela: string
          total_publicado_municipal: number | null
          updated_at: string
          valor_apurado_investsus: number | null
          valor_homologado: number | null
          valor_transferido: number | null
        }
        ComputedFields: never
        Insert: {
          acerto_contas?: number | null
          acerto_identificacao?: string | null
          competencia: string
          conciliacao_excecao_em?: string | null
          conciliacao_excecao_por?: string | null
          conclusao_ocorrencia?: string | null
          created_at?: string
          created_by?: string | null
          credito_fms_data?: string | null
          credito_fms_link?: string | null
          credito_fms_numero_sei?: string | null
          credito_fms_referencia?: string | null
          credito_fms_valor?: number | null
          desconto_identificacao?: string | null
          desconto_saldo?: number | null
          encerrada_em?: string | null
          encerrada_por?: string | null
          etapas_concluidas?: NonNullable<Json>
          etapas_reconferir?: number[]
          exercicio_referencia: number
          fonte_recurso_atual?: string | null
          fonte_saldo_afc?: string | null
          id?: string
          investsus_auditoria?: NonNullable<Json>
          investsus_carga_em?: string | null
          investsus_confirmacao_em?: string | null
          investsus_ocorrencia?: string | null
          investsus_resumo?: Json | null
          justificativa_conciliacao?: string | null
          justificativa_credito?: string | null
          link_processo_sei?: string | null
          municipal_config?: NonNullable<Json>
          observacao?: string | null
          manifestacao_financeira_afc?: Json | null
          portaria_conferencia?: Json | null
          portaria_gm_data_ato?: string | null
          portaria_gm_data_publicacao?: string | null
          portaria_gm_edicao?: string | null
          portaria_gm_numero?: string | null
          portaria_gm_pagina?: string | null
          portaria_gm_secao?: string | null
          portaria_gm_url_dou?: string | null
          prestacao_aprovada_em?: string | null
          prestacao_observacao?: string | null
          prestacao_prazo?: string | null
          prestacao_recebida_em?: string | null
          prestacao_status?: string
          processo_sei?: string | null
          relatorio_gerado_em?: string | null
          saldo_afc_anterior?: number | null
          status?: string
          tipo_parcela?: string
          total_publicado_municipal?: number | null
          updated_at?: string
          valor_apurado_investsus?: number | null
          valor_homologado?: number | null
          valor_transferido?: number | null
        }
        Update: {
          acerto_contas?: number | null
          acerto_identificacao?: string | null
          competencia?: string
          conciliacao_excecao_em?: string | null
          conciliacao_excecao_por?: string | null
          conclusao_ocorrencia?: string | null
          created_at?: string
          created_by?: string | null
          credito_fms_data?: string | null
          credito_fms_link?: string | null
          credito_fms_numero_sei?: string | null
          credito_fms_referencia?: string | null
          credito_fms_valor?: number | null
          desconto_identificacao?: string | null
          desconto_saldo?: number | null
          encerrada_em?: string | null
          encerrada_por?: string | null
          etapas_concluidas?: NonNullable<Json>
          etapas_reconferir?: number[]
          exercicio_referencia?: number
          fonte_recurso_atual?: string | null
          fonte_saldo_afc?: string | null
          id?: string
          investsus_auditoria?: NonNullable<Json>
          investsus_carga_em?: string | null
          investsus_confirmacao_em?: string | null
          investsus_ocorrencia?: string | null
          investsus_resumo?: Json | null
          justificativa_conciliacao?: string | null
          justificativa_credito?: string | null
          link_processo_sei?: string | null
          municipal_config?: NonNullable<Json>
          observacao?: string | null
          manifestacao_financeira_afc?: Json | null
          portaria_conferencia?: Json | null
          portaria_gm_data_ato?: string | null
          portaria_gm_data_publicacao?: string | null
          portaria_gm_edicao?: string | null
          portaria_gm_numero?: string | null
          portaria_gm_pagina?: string | null
          portaria_gm_secao?: string | null
          portaria_gm_url_dou?: string | null
          prestacao_aprovada_em?: string | null
          prestacao_observacao?: string | null
          prestacao_prazo?: string | null
          prestacao_recebida_em?: string | null
          prestacao_status?: string
          processo_sei?: string | null
          relatorio_gerado_em?: string | null
          saldo_afc_anterior?: number | null
          status?: string
          tipo_parcela?: string
          total_publicado_municipal?: number | null
          updated_at?: string
          valor_apurado_investsus?: number | null
          valor_homologado?: number | null
          valor_transferido?: number | null
        }
        Relationships: []
      }
      piso_documento_assinaturas: {
        Row: {
          assinado_em: string
          assinado_por: string | null
          cargo: string | null
          created_at: string
          documento_id: string
          id: string
          servidor_nome: string | null
          slot: string
        }
        ComputedFields: never
        Insert: {
          assinado_em?: string
          assinado_por?: string | null
          cargo?: string | null
          created_at?: string
          documento_id: string
          id?: string
          servidor_nome?: string | null
          slot: string
        }
        Update: {
          assinado_em?: string
          assinado_por?: string | null
          cargo?: string | null
          created_at?: string
          documento_id?: string
          id?: string
          servidor_nome?: string | null
          slot?: string
        }
        Relationships: [
          {
            foreignKeyName: "piso_documento_assinaturas_documento_id_fkey"
            columns: ["documento_id"]
            isOneToOne: false
            referencedRelation: "piso_documentos"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_documentos: {
        Row: {
          competencia_id: string
          created_at: string
          dados: NonNullable<Json>
          data_documento: string | null
          id: string
          link_sei: string | null
          numero: string | null
          numero_sei: string | null
          obrigacao_id: string | null
          participante_id: string | null
          subempenho_id: string | null
          tipo: string
          updated_at: string
          updated_by: string | null
          updated_by_nome: string | null
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          created_at?: string
          dados?: NonNullable<Json>
          data_documento?: string | null
          id?: string
          link_sei?: string | null
          numero?: string | null
          numero_sei?: string | null
          obrigacao_id?: string | null
          participante_id?: string | null
          subempenho_id?: string | null
          tipo: string
          updated_at?: string
          updated_by?: string | null
          updated_by_nome?: string | null
        }
        Update: {
          competencia_id?: string
          created_at?: string
          dados?: NonNullable<Json>
          data_documento?: string | null
          id?: string
          link_sei?: string | null
          numero?: string | null
          numero_sei?: string | null
          obrigacao_id?: string | null
          participante_id?: string | null
          subempenho_id?: string | null
          tipo?: string
          updated_at?: string
          updated_by?: string | null
          updated_by_nome?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "piso_documentos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "piso_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_documentos_obrigacao_id_fkey"
            columns: ["obrigacao_id"]
            isOneToOne: false
            referencedRelation: "piso_ne_compartilhadas"
            referencedColumns: ["origem_id"]
          },
          {
            foreignKeyName: "piso_documentos_obrigacao_id_fkey"
            columns: ["obrigacao_id"]
            isOneToOne: false
            referencedRelation: "piso_obrigacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_documentos_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: false
            referencedRelation: "piso_participantes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_documentos_subempenho_id_fkey"
            columns: ["subempenho_id"]
            isOneToOne: false
            referencedRelation: "piso_subempenhos"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_encaminhamentos: {
        Row: {
          acao: string
          destino: string | null
          documento_id: string
          id: string
          motivo: string | null
          ocorrido_em: string
          usuario_id: string | null
          usuario_nome: string | null
        }
        ComputedFields: never
        Insert: {
          acao?: string
          destino?: string | null
          documento_id: string
          id?: string
          motivo?: string | null
          ocorrido_em?: string
          usuario_id?: string | null
          usuario_nome?: string | null
        }
        Update: {
          acao?: string
          destino?: string | null
          documento_id?: string
          id?: string
          motivo?: string | null
          ocorrido_em?: string
          usuario_id?: string | null
          usuario_nome?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "piso_encaminhamentos_documento_id_fkey"
            columns: ["documento_id"]
            isOneToOne: false
            referencedRelation: "piso_documentos"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_feriados: {
        Row: {
          created_at: string
          data: string
          descricao: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          data: string
          descricao: string
        }
        Update: {
          created_at?: string
          data?: string
          descricao?: string
        }
        Relationships: []
      }
      piso_notificacoes_email: {
        Row: {
          assunto: string
          competencia_id: string
          corpo: string
          created_at: string
          destinatarios: string[]
          enviado_em: string | null
          enviado_por: string | null
          enviado_por_nome: string | null
          id: string
          participante_id: string
          processo_sei_link: string | null
          processo_sei_numero: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          assunto?: string
          competencia_id: string
          corpo?: string
          created_at?: string
          destinatarios?: string[]
          enviado_em?: string | null
          enviado_por?: string | null
          enviado_por_nome?: string | null
          id?: string
          participante_id: string
          processo_sei_link?: string | null
          processo_sei_numero?: string | null
          updated_at?: string
        }
        Update: {
          assunto?: string
          competencia_id?: string
          corpo?: string
          created_at?: string
          destinatarios?: string[]
          enviado_em?: string | null
          enviado_por?: string | null
          enviado_por_nome?: string | null
          id?: string
          participante_id?: string
          processo_sei_link?: string | null
          processo_sei_numero?: string | null
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "piso_notificacoes_email_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "piso_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_notificacoes_email_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: true
            referencedRelation: "piso_participantes"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_obrigacoes: {
        Row: {
          alocacao_manual: boolean
          cr_dotacao: string | null
          created_at: string
          data_movimento_liquidacao: string | null
          data_pagamento: string | null
          data_programacao: string | null
          data_solicitacao_liquidacao: string | null
          exercicio: number | null
          fonte: string | null
          id: string
          link_processo_sei: string | null
          movimento_transmitido: boolean
          ne_competencias: string[] | null
          ne_origem_id: string | null
          observacao: string | null
          origem_recurso: string
          participante_id: string
          processo_sei: string | null
          saldo_disponivel: number | null
          updated_at: string
          valor_a_liquidar: number | null
          valor_anulado: number | null
          valor_aplicado: number | null
          valor_empenhado: number | null
          valor_pago: number | null
          valor_solicitado: number | null
        }
        ComputedFields: never
        Insert: {
          alocacao_manual?: boolean
          cr_dotacao?: string | null
          created_at?: string
          data_movimento_liquidacao?: string | null
          data_pagamento?: string | null
          data_programacao?: string | null
          data_solicitacao_liquidacao?: string | null
          exercicio?: number | null
          fonte?: string | null
          id?: string
          link_processo_sei?: string | null
          movimento_transmitido?: boolean
          ne_competencias?: string[] | null
          ne_origem_id?: string | null
          observacao?: string | null
          origem_recurso?: string
          participante_id: string
          processo_sei?: string | null
          saldo_disponivel?: number | null
          updated_at?: string
          valor_a_liquidar?: number | null
          valor_anulado?: number | null
          valor_aplicado?: number | null
          valor_empenhado?: number | null
          valor_pago?: number | null
          valor_solicitado?: number | null
        }
        Update: {
          alocacao_manual?: boolean
          cr_dotacao?: string | null
          created_at?: string
          data_movimento_liquidacao?: string | null
          data_pagamento?: string | null
          data_programacao?: string | null
          data_solicitacao_liquidacao?: string | null
          exercicio?: number | null
          fonte?: string | null
          id?: string
          link_processo_sei?: string | null
          movimento_transmitido?: boolean
          ne_competencias?: string[] | null
          ne_origem_id?: string | null
          observacao?: string | null
          origem_recurso?: string
          participante_id?: string
          processo_sei?: string | null
          saldo_disponivel?: number | null
          updated_at?: string
          valor_a_liquidar?: number | null
          valor_anulado?: number | null
          valor_aplicado?: number | null
          valor_empenhado?: number | null
          valor_pago?: number | null
          valor_solicitado?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "piso_obrigacoes_ne_origem_id_fkey"
            columns: ["ne_origem_id"]
            isOneToOne: false
            referencedRelation: "piso_ne_compartilhadas"
            referencedColumns: ["origem_id"]
          },
          {
            foreignKeyName: "piso_obrigacoes_ne_origem_id_fkey"
            columns: ["ne_origem_id"]
            isOneToOne: false
            referencedRelation: "piso_obrigacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_obrigacoes_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: false
            referencedRelation: "piso_participantes"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_ocorrencias: {
        Row: {
          arquivo_id: string | null
          categoria: string
          cnes: string | null
          competencia_id: string
          cpf_mascarado: string | null
          created_at: string
          dados: NonNullable<Json>
          descricao: string | null
          id: string
          instituicao_nome: string | null
          linha: number | null
          participante_id: string | null
          regra: string
          severidade: string
        }
        ComputedFields: never
        Insert: {
          arquivo_id?: string | null
          categoria?: string
          cnes?: string | null
          competencia_id: string
          cpf_mascarado?: string | null
          created_at?: string
          dados?: NonNullable<Json>
          descricao?: string | null
          id?: string
          instituicao_nome?: string | null
          linha?: number | null
          participante_id?: string | null
          regra: string
          severidade?: string
        }
        Update: {
          arquivo_id?: string | null
          categoria?: string
          cnes?: string | null
          competencia_id?: string
          cpf_mascarado?: string | null
          created_at?: string
          dados?: NonNullable<Json>
          descricao?: string | null
          id?: string
          instituicao_nome?: string | null
          linha?: number | null
          participante_id?: string | null
          regra?: string
          severidade?: string
        }
        Relationships: [
          {
            foreignKeyName: "piso_ocorrencias_arquivo_id_fkey"
            columns: ["arquivo_id"]
            isOneToOne: false
            referencedRelation: "piso_arquivos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_ocorrencias_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "piso_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_ocorrencias_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: false
            referencedRelation: "piso_participantes"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_participante_cnes: {
        Row: {
          cnes: string
          created_at: string
          id: string
          nome_estabelecimento: string | null
          participante_id: string
        }
        ComputedFields: never
        Insert: {
          cnes: string
          created_at?: string
          id?: string
          nome_estabelecimento?: string | null
          participante_id: string
        }
        Update: {
          cnes?: string
          created_at?: string
          id?: string
          nome_estabelecimento?: string | null
          participante_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "piso_participante_cnes_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: false
            referencedRelation: "piso_participantes"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_participantes: {
        Row: {
          auditoria_resumo: Json | null
          competencia_id: string
          created_at: string
          data_envio: string | null
          data_retorno: string | null
          id: string
          observacao: string | null
          prestador_id: string
          sem_elegiveis: boolean
          situacao: string
          updated_at: string
          valor_devido: number | null
          valor_recurso_atual: number | null
          valor_saldo_afc: number | null
        }
        ComputedFields: never
        Insert: {
          auditoria_resumo?: Json | null
          competencia_id: string
          created_at?: string
          data_envio?: string | null
          data_retorno?: string | null
          id?: string
          observacao?: string | null
          prestador_id: string
          sem_elegiveis?: boolean
          situacao?: string
          updated_at?: string
          valor_devido?: number | null
          valor_recurso_atual?: number | null
          valor_saldo_afc?: number | null
        }
        Update: {
          auditoria_resumo?: Json | null
          competencia_id?: string
          created_at?: string
          data_envio?: string | null
          data_retorno?: string | null
          id?: string
          observacao?: string | null
          prestador_id?: string
          sem_elegiveis?: boolean
          situacao?: string
          updated_at?: string
          valor_devido?: number | null
          valor_recurso_atual?: number | null
          valor_saldo_afc?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "piso_participantes_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "piso_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_participantes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_subempenhos: {
        Row: {
          competencia_id: string
          created_at: string
          id: string
          legado: boolean
          obrigacao_id: string
          participante_id: string
          sequencia: number
          updated_at: string
          valor: number | null
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          created_at?: string
          id?: string
          legado?: boolean
          obrigacao_id: string
          participante_id: string
          sequencia: number
          updated_at?: string
          valor?: number | null
        }
        Update: {
          competencia_id?: string
          created_at?: string
          id?: string
          legado?: boolean
          obrigacao_id?: string
          participante_id?: string
          sequencia?: number
          updated_at?: string
          valor?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "piso_subempenhos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "piso_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_subempenhos_obrigacao_id_fkey"
            columns: ["obrigacao_id"]
            isOneToOne: false
            referencedRelation: "piso_ne_compartilhadas"
            referencedColumns: ["origem_id"]
          },
          {
            foreignKeyName: "piso_subempenhos_obrigacao_id_fkey"
            columns: ["obrigacao_id"]
            isOneToOne: false
            referencedRelation: "piso_obrigacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "piso_subempenhos_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: false
            referencedRelation: "piso_participantes"
            referencedColumns: ["id"]
          },
        ]
      }
      prestacao_prazo_avisos: {
        Row: {
          created_at: string
          id: string
          lancamento_id: string | null
          marco: string
          prestacao_id: string | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: string
          lancamento_id?: string | null
          marco: string
          prestacao_id?: string | null
        }
        Update: {
          created_at?: string
          id?: string
          lancamento_id?: string | null
          marco?: string
          prestacao_id?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "prestacao_prazo_avisos_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "prestacao_prazo_avisos_prestacao_id_fkey"
            columns: ["prestacao_id"]
            isOneToOne: false
            referencedRelation: "prestacoes_contas"
            referencedColumns: ["id"]
          },
        ]
      }
      prestacoes_contas: {
        Row: {
          created_at: string
          data_baixa_contabil: string | null
          data_enc_cgm: string | null
          data_envio_entidade: string | null
          data_parecer_ses: string | null
          data_recebimento: string | null
          data_retorno_cgm: string | null
          data_retorno_entidade: string | null
          decidido_em: string | null
          decidido_por: string | null
          exercicio_baixa: number | null
          id: string
          lancamento_id: string | null
          link_manifestacao_cgm_sei: string | null
          link_parecer_ses_sei: string | null
          link_prestacao_sei: string | null
          link_relatorio_analise_sei: string | null
          numero_processo_pc: string | null
          numero_sei_manifestacao_cgm: string | null
          numero_sei_parecer_ses: string | null
          numero_sei_prestacao: string | null
          numero_sei_relatorio_analise: string | null
          observacao: string | null
          parecer: string | null
          pvh_data_limite: string | null
          pvh_pagamento_id: string | null
          pvh_prazo_dias: number | null
          redistribuir: boolean
          responsavel_id: string | null
          situacao_baixa: string | null
          status: string
          status_cgm: string | null
          updated_at: string
          valor_aprovado: number | null
          valor_glosado: number | null
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          data_baixa_contabil?: string | null
          data_enc_cgm?: string | null
          data_envio_entidade?: string | null
          data_parecer_ses?: string | null
          data_recebimento?: string | null
          data_retorno_cgm?: string | null
          data_retorno_entidade?: string | null
          decidido_em?: string | null
          decidido_por?: string | null
          exercicio_baixa?: number | null
          id?: string
          lancamento_id?: string | null
          link_manifestacao_cgm_sei?: string | null
          link_parecer_ses_sei?: string | null
          link_prestacao_sei?: string | null
          link_relatorio_analise_sei?: string | null
          numero_processo_pc?: string | null
          numero_sei_manifestacao_cgm?: string | null
          numero_sei_parecer_ses?: string | null
          numero_sei_prestacao?: string | null
          numero_sei_relatorio_analise?: string | null
          observacao?: string | null
          parecer?: string | null
          pvh_data_limite?: string | null
          pvh_pagamento_id?: string | null
          pvh_prazo_dias?: number | null
          redistribuir?: boolean
          responsavel_id?: string | null
          situacao_baixa?: string | null
          status?: string
          status_cgm?: string | null
          updated_at?: string
          valor_aprovado?: number | null
          valor_glosado?: number | null
        }
        Update: {
          created_at?: string
          data_baixa_contabil?: string | null
          data_enc_cgm?: string | null
          data_envio_entidade?: string | null
          data_parecer_ses?: string | null
          data_recebimento?: string | null
          data_retorno_cgm?: string | null
          data_retorno_entidade?: string | null
          decidido_em?: string | null
          decidido_por?: string | null
          exercicio_baixa?: number | null
          id?: string
          lancamento_id?: string | null
          link_manifestacao_cgm_sei?: string | null
          link_parecer_ses_sei?: string | null
          link_prestacao_sei?: string | null
          link_relatorio_analise_sei?: string | null
          numero_processo_pc?: string | null
          numero_sei_manifestacao_cgm?: string | null
          numero_sei_parecer_ses?: string | null
          numero_sei_prestacao?: string | null
          numero_sei_relatorio_analise?: string | null
          observacao?: string | null
          parecer?: string | null
          pvh_data_limite?: string | null
          pvh_pagamento_id?: string | null
          pvh_prazo_dias?: number | null
          redistribuir?: boolean
          responsavel_id?: string | null
          situacao_baixa?: string | null
          status?: string
          status_cgm?: string | null
          updated_at?: string
          valor_aprovado?: number | null
          valor_glosado?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "prestacoes_contas_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: true
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "prestacoes_contas_pvh_pagamento_id_fkey"
            columns: ["pvh_pagamento_id"]
            isOneToOne: false
            referencedRelation: "pvh_pagamentos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "prestacoes_contas_responsavel_id_fkey"
            columns: ["responsavel_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      prestacoes_contas_interacoes: {
        Row: {
          autor_nome: string | null
          created_at: string
          descricao: string | null
          id: string
          link_sei: string | null
          numero_sei: string | null
          prestacao_id: string
          tipo: string
        }
        ComputedFields: never
        Insert: {
          autor_nome?: string | null
          created_at?: string
          descricao?: string | null
          id?: string
          link_sei?: string | null
          numero_sei?: string | null
          prestacao_id: string
          tipo: string
        }
        Update: {
          autor_nome?: string | null
          created_at?: string
          descricao?: string | null
          id?: string
          link_sei?: string | null
          numero_sei?: string | null
          prestacao_id?: string
          tipo?: string
        }
        Relationships: [
          {
            foreignKeyName: "prestacoes_contas_interacoes_prestacao_id_fkey"
            columns: ["prestacao_id"]
            isOneToOne: false
            referencedRelation: "prestacoes_contas"
            referencedColumns: ["id"]
          },
        ]
      }
      prestador_cnes: {
        Row: {
          cnes: string
          created_at: string
          id: string
          nome_estabelecimento: string | null
          prestador_id: string
        }
        ComputedFields: never
        Insert: {
          cnes: string
          created_at?: string
          id?: string
          nome_estabelecimento?: string | null
          prestador_id: string
        }
        Update: {
          cnes?: string
          created_at?: string
          id?: string
          nome_estabelecimento?: string | null
          prestador_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "prestador_cnes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      prestador_emails: {
        Row: {
          created_at: string
          email: string
          id: string
          prestador_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          email: string
          id?: string
          prestador_id: string
        }
        Update: {
          created_at?: string
          email?: string
          id?: string
          prestador_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "prestador_emails_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      prestadores: {
        Row: {
          cnpj: string | null
          created_at: string
          data_cadastro: string
          id: string
          nome_instituicao: string
          status: Database["public"]["Enums"]["status_prestador"]
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          cnpj?: string | null
          created_at?: string
          data_cadastro?: string
          id?: string
          nome_instituicao: string
          status?: Database["public"]["Enums"]["status_prestador"]
          updated_at?: string
        }
        Update: {
          cnpj?: string | null
          created_at?: string
          data_cadastro?: string
          id?: string
          nome_instituicao?: string
          status?: Database["public"]["Enums"]["status_prestador"]
          updated_at?: string
        }
        Relationships: []
      }
      profiles: {
        Row: {
          cargo: string | null
          created_at: string
          email: string
          id: string
          nome: string
          setor: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          cargo?: string | null
          created_at?: string
          email: string
          id: string
          nome: string
          setor?: string | null
          updated_at?: string
        }
        Update: {
          cargo?: string | null
          created_at?: string
          email?: string
          id?: string
          nome?: string
          setor?: string | null
          updated_at?: string
        }
        Relationships: []
      }
      pvh_competencias: {
        Row: {
          competencia: string
          created_at: string
          created_by: string | null
          encerrada_em: string | null
          encerrada_por: string | null
          etapas_concluidas: NonNullable<Json>
          etapas_reconferir: number[]
          id: string
          justificativa_divergencia: string | null
          memorando_municipal_link: string | null
          memorando_municipal_numero: string | null
          minuta_municipal_link: string | null
          minuta_municipal_numero: string | null
          normativa_id: string | null
          observacao: string | null
          portaria_estadual_data: string | null
          portaria_estadual_numero: string | null
          portaria_estadual_sei_link: string | null
          portaria_estadual_sei_numero: string | null
          portaria_estadual_url: string | null
          portaria_municipal_data: string | null
          portaria_municipal_link: string | null
          portaria_municipal_numero: string | null
          recurso_fms_data: string | null
          recurso_fms_link: string | null
          recurso_fms_referencia: string | null
          recurso_fms_valor: number | null
          status: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          competencia: string
          created_at?: string
          created_by?: string | null
          encerrada_em?: string | null
          encerrada_por?: string | null
          etapas_concluidas?: NonNullable<Json>
          etapas_reconferir?: number[]
          id?: string
          justificativa_divergencia?: string | null
          memorando_municipal_link?: string | null
          memorando_municipal_numero?: string | null
          minuta_municipal_link?: string | null
          minuta_municipal_numero?: string | null
          normativa_id?: string | null
          observacao?: string | null
          portaria_estadual_data?: string | null
          portaria_estadual_numero?: string | null
          portaria_estadual_sei_link?: string | null
          portaria_estadual_sei_numero?: string | null
          portaria_estadual_url?: string | null
          portaria_municipal_data?: string | null
          portaria_municipal_link?: string | null
          portaria_municipal_numero?: string | null
          recurso_fms_data?: string | null
          recurso_fms_link?: string | null
          recurso_fms_referencia?: string | null
          recurso_fms_valor?: number | null
          status?: string
          updated_at?: string
        }
        Update: {
          competencia?: string
          created_at?: string
          created_by?: string | null
          encerrada_em?: string | null
          encerrada_por?: string | null
          etapas_concluidas?: NonNullable<Json>
          etapas_reconferir?: number[]
          id?: string
          justificativa_divergencia?: string | null
          memorando_municipal_link?: string | null
          memorando_municipal_numero?: string | null
          minuta_municipal_link?: string | null
          minuta_municipal_numero?: string | null
          normativa_id?: string | null
          observacao?: string | null
          portaria_estadual_data?: string | null
          portaria_estadual_numero?: string | null
          portaria_estadual_sei_link?: string | null
          portaria_estadual_sei_numero?: string | null
          portaria_estadual_url?: string | null
          portaria_municipal_data?: string | null
          portaria_municipal_link?: string | null
          portaria_municipal_numero?: string | null
          recurso_fms_data?: string | null
          recurso_fms_link?: string | null
          recurso_fms_referencia?: string | null
          recurso_fms_valor?: number | null
          status?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "pvh_competencias_normativa_id_fkey"
            columns: ["normativa_id"]
            isOneToOne: false
            referencedRelation: "pvh_normativas"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_documento_assinaturas: {
        Row: {
          assinado_em: string
          assinante_nome: string
          cargo: string | null
          codigo_sei: string | null
          created_at: string
          documento_id: string
          id: string
          motivo_revogacao: string | null
          papel_funcao: string
          registrado_por: string | null
          registrado_por_nome: string | null
          revogado_em: string | null
          revogado_por: string | null
          revogado_por_nome: string | null
          slot: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          assinado_em?: string
          assinante_nome: string
          cargo?: string | null
          codigo_sei?: string | null
          created_at?: string
          documento_id: string
          id?: string
          motivo_revogacao?: string | null
          papel_funcao: string
          registrado_por?: string | null
          registrado_por_nome?: string | null
          revogado_em?: string | null
          revogado_por?: string | null
          revogado_por_nome?: string | null
          slot?: string | null
          updated_at?: string
        }
        Update: {
          assinado_em?: string
          assinante_nome?: string
          cargo?: string | null
          codigo_sei?: string | null
          created_at?: string
          documento_id?: string
          id?: string
          motivo_revogacao?: string | null
          papel_funcao?: string
          registrado_por?: string | null
          registrado_por_nome?: string | null
          revogado_em?: string | null
          revogado_por?: string | null
          revogado_por_nome?: string | null
          slot?: string | null
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "pvh_documento_assinaturas_documento_id_fkey"
            columns: ["documento_id"]
            isOneToOne: false
            referencedRelation: "pvh_documentos"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_documento_tipos: {
        Row: {
          ativo: boolean
          codigo: string
          created_at: string
          descricao: string | null
          etapa: number
          exige_assinatura: boolean
          exige_data: boolean
          exige_link: boolean
          exige_numero: boolean
          exige_numero_sei: boolean
          ordem: number
          titulo: string
        }
        ComputedFields: never
        Insert: {
          ativo?: boolean
          codigo: string
          created_at?: string
          descricao?: string | null
          etapa: number
          exige_assinatura?: boolean
          exige_data?: boolean
          exige_link?: boolean
          exige_numero?: boolean
          exige_numero_sei?: boolean
          ordem?: number
          titulo: string
        }
        Update: {
          ativo?: boolean
          codigo?: string
          created_at?: string
          descricao?: string | null
          etapa?: number
          exige_assinatura?: boolean
          exige_data?: boolean
          exige_link?: boolean
          exige_numero?: boolean
          exige_numero_sei?: boolean
          ordem?: number
          titulo?: string
        }
        Relationships: []
      }
      pvh_documentos: {
        Row: {
          competencia_id: string
          created_at: string
          created_by: string | null
          dados: NonNullable<Json>
          data_documento: string | null
          id: string
          link_documento: string | null
          normativa_referenciada_id: string | null
          numero: string | null
          numero_sei: string | null
          participante_id: string | null
          referencia_normativa_texto: string | null
          tipo_codigo: string
          updated_at: string
          updated_by: string | null
          updated_by_nome: string | null
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          created_at?: string
          created_by?: string | null
          dados?: NonNullable<Json>
          data_documento?: string | null
          id?: string
          link_documento?: string | null
          normativa_referenciada_id?: string | null
          numero?: string | null
          numero_sei?: string | null
          participante_id?: string | null
          referencia_normativa_texto?: string | null
          tipo_codigo: string
          updated_at?: string
          updated_by?: string | null
          updated_by_nome?: string | null
        }
        Update: {
          competencia_id?: string
          created_at?: string
          created_by?: string | null
          dados?: NonNullable<Json>
          data_documento?: string | null
          id?: string
          link_documento?: string | null
          normativa_referenciada_id?: string | null
          numero?: string | null
          numero_sei?: string | null
          participante_id?: string | null
          referencia_normativa_texto?: string | null
          tipo_codigo?: string
          updated_at?: string
          updated_by?: string | null
          updated_by_nome?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "pvh_documentos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "pvh_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_documentos_normativa_referenciada_id_fkey"
            columns: ["normativa_referenciada_id"]
            isOneToOne: false
            referencedRelation: "pvh_normativas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_documentos_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: false
            referencedRelation: "pvh_participantes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_documentos_tipo_codigo_fkey"
            columns: ["tipo_codigo"]
            isOneToOne: false
            referencedRelation: "pvh_documento_tipos"
            referencedColumns: ["codigo"]
          },
        ]
      }
      pvh_empenho_alocacoes: {
        Row: {
          created_at: string
          created_by: string | null
          empenho_id: string
          id: string
          observacao: string | null
          participante_id: string
          updated_at: string
          valor_alocado: number
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          created_by?: string | null
          empenho_id: string
          id?: string
          observacao?: string | null
          participante_id: string
          updated_at?: string
          valor_alocado: number
        }
        Update: {
          created_at?: string
          created_by?: string | null
          empenho_id?: string
          id?: string
          observacao?: string | null
          participante_id?: string
          updated_at?: string
          valor_alocado?: number
        }
        Relationships: [
          {
            foreignKeyName: "pvh_empenho_alocacoes_empenho_id_fkey"
            columns: ["empenho_id"]
            isOneToOne: false
            referencedRelation: "pvh_empenhos"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_empenho_alocacoes_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: false
            referencedRelation: "pvh_participantes"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_empenho_anulacoes: {
        Row: {
          created_at: string
          created_by: string | null
          data_anulacao: string
          empenho_id: string
          id: string
          link_sei: string
          motivo: string
          numero_sei: string
          valor_anulado: number
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          created_by?: string | null
          data_anulacao: string
          empenho_id: string
          id?: string
          link_sei: string
          motivo: string
          numero_sei: string
          valor_anulado: number
        }
        Update: {
          created_at?: string
          created_by?: string | null
          data_anulacao?: string
          empenho_id?: string
          id?: string
          link_sei?: string
          motivo?: string
          numero_sei?: string
          valor_anulado?: number
        }
        Relationships: [
          {
            foreignKeyName: "pvh_empenho_anulacoes_empenho_id_fkey"
            columns: ["empenho_id"]
            isOneToOne: true
            referencedRelation: "pvh_empenhos"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_empenho_competencias: {
        Row: {
          competencia: string
          created_at: string
          created_by: string | null
          empenho_id: string
          id: string
          observacao: string | null
          origem_vinculo: string
        }
        ComputedFields: never
        Insert: {
          competencia: string
          created_at?: string
          created_by?: string | null
          empenho_id: string
          id?: string
          observacao?: string | null
          origem_vinculo?: string
        }
        Update: {
          competencia?: string
          created_at?: string
          created_by?: string | null
          empenho_id?: string
          id?: string
          observacao?: string | null
          origem_vinculo?: string
        }
        Relationships: [
          {
            foreignKeyName: "pvh_empenho_competencias_empenho_id_fkey"
            columns: ["empenho_id"]
            isOneToOne: false
            referencedRelation: "pvh_empenhos"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_empenho_solicitacao_assinaturas: {
        Row: {
          assinado_em: string
          assinado_por: string | null
          assinado_por_nome: string | null
          cargo: string | null
          codigo_sei: string | null
          created_at: string
          empenho_id: string
          id: string
          motivo_revogacao: string | null
          revogado_em: string | null
          revogado_por: string | null
          revogado_por_nome: string | null
          servidor_nome: string
          slot: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          assinado_em?: string
          assinado_por?: string | null
          assinado_por_nome?: string | null
          cargo?: string | null
          codigo_sei?: string | null
          created_at?: string
          empenho_id: string
          id?: string
          motivo_revogacao?: string | null
          revogado_em?: string | null
          revogado_por?: string | null
          revogado_por_nome?: string | null
          servidor_nome: string
          slot: string
          updated_at?: string
        }
        Update: {
          assinado_em?: string
          assinado_por?: string | null
          assinado_por_nome?: string | null
          cargo?: string | null
          codigo_sei?: string | null
          created_at?: string
          empenho_id?: string
          id?: string
          motivo_revogacao?: string | null
          revogado_em?: string | null
          revogado_por?: string | null
          revogado_por_nome?: string | null
          servidor_nome?: string
          slot?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "pvh_empenho_solicitacao_assinaturas_empenho_id_fkey"
            columns: ["empenho_id"]
            isOneToOne: false
            referencedRelation: "pvh_empenhos"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_empenhos: {
        Row: {
          ano: number
          cr_dotacao: string | null
          created_at: string
          created_by: string | null
          data_emissao: string | null
          fonte_recurso: string | null
          id: string
          natureza_despesa: string | null
          nota_empenho_sei_link: string | null
          nota_empenho_sei_numero: string | null
          numero_ne: string | null
          observacao: string | null
          prestador_id: string
          processo_anual_id: string | null
          solicitacao_competencia_id: string | null
          solicitacao_data: string | null
          solicitacao_enviada_aco: boolean
          solicitacao_enviada_aco_em: string | null
          solicitacao_enviada_aco_por: string | null
          solicitacao_enviada_aco_por_nome: string | null
          solicitacao_enviada_em: string | null
          solicitacao_enviada_por: string | null
          solicitacao_enviada_por_nome: string | null
          solicitacao_enviada_sefaz: boolean
          solicitacao_sei_link: string | null
          solicitacao_sei_numero: string | null
          status: string
          updated_at: string
          valor_solicitado: number | null
          valor_total: number | null
        }
        ComputedFields: never
        Insert: {
          ano: number
          cr_dotacao?: string | null
          created_at?: string
          created_by?: string | null
          data_emissao?: string | null
          fonte_recurso?: string | null
          id?: string
          natureza_despesa?: string | null
          nota_empenho_sei_link?: string | null
          nota_empenho_sei_numero?: string | null
          numero_ne?: string | null
          observacao?: string | null
          prestador_id: string
          processo_anual_id?: string | null
          solicitacao_competencia_id?: string | null
          solicitacao_data?: string | null
          solicitacao_enviada_aco?: boolean
          solicitacao_enviada_aco_em?: string | null
          solicitacao_enviada_aco_por?: string | null
          solicitacao_enviada_aco_por_nome?: string | null
          solicitacao_enviada_em?: string | null
          solicitacao_enviada_por?: string | null
          solicitacao_enviada_por_nome?: string | null
          solicitacao_enviada_sefaz?: boolean
          solicitacao_sei_link?: string | null
          solicitacao_sei_numero?: string | null
          status?: string
          updated_at?: string
          valor_solicitado?: number | null
          valor_total?: number | null
        }
        Update: {
          ano?: number
          cr_dotacao?: string | null
          created_at?: string
          created_by?: string | null
          data_emissao?: string | null
          fonte_recurso?: string | null
          id?: string
          natureza_despesa?: string | null
          nota_empenho_sei_link?: string | null
          nota_empenho_sei_numero?: string | null
          numero_ne?: string | null
          observacao?: string | null
          prestador_id?: string
          processo_anual_id?: string | null
          solicitacao_competencia_id?: string | null
          solicitacao_data?: string | null
          solicitacao_enviada_aco?: boolean
          solicitacao_enviada_aco_em?: string | null
          solicitacao_enviada_aco_por?: string | null
          solicitacao_enviada_aco_por_nome?: string | null
          solicitacao_enviada_em?: string | null
          solicitacao_enviada_por?: string | null
          solicitacao_enviada_por_nome?: string | null
          solicitacao_enviada_sefaz?: boolean
          solicitacao_sei_link?: string | null
          solicitacao_sei_numero?: string | null
          status?: string
          updated_at?: string
          valor_solicitado?: number | null
          valor_total?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "pvh_empenhos_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_empenhos_processo_anual_id_fkey"
            columns: ["processo_anual_id"]
            isOneToOne: false
            referencedRelation: "pvh_processos_anuais"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_empenhos_solicitacao_competencia_id_fkey"
            columns: ["solicitacao_competencia_id"]
            isOneToOne: false
            referencedRelation: "pvh_competencias"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_normativas: {
        Row: {
          ativa: boolean
          codigo: string
          created_at: string
          created_by: string | null
          data_ato: string | null
          id: string
          numero: string | null
          observacao: string | null
          tipo: string
          titulo: string
          url_oficial: string | null
          vigencia_fim: string | null
          vigencia_inicio: string
        }
        ComputedFields: never
        Insert: {
          ativa?: boolean
          codigo: string
          created_at?: string
          created_by?: string | null
          data_ato?: string | null
          id?: string
          numero?: string | null
          observacao?: string | null
          tipo?: string
          titulo: string
          url_oficial?: string | null
          vigencia_fim?: string | null
          vigencia_inicio: string
        }
        Update: {
          ativa?: boolean
          codigo?: string
          created_at?: string
          created_by?: string | null
          data_ato?: string | null
          id?: string
          numero?: string | null
          observacao?: string | null
          tipo?: string
          titulo?: string
          url_oficial?: string | null
          vigencia_fim?: string | null
          vigencia_inicio?: string
        }
        Relationships: []
      }
      pvh_notificacoes_email: {
        Row: {
          assunto: string
          competencia_id: string
          corpo: string
          created_at: string
          destinatarios: string[]
          enviado_em: string | null
          enviado_por: string | null
          enviado_por_nome: string | null
          id: string
          participante_id: string
          processo_sei_link: string | null
          processo_sei_numero: string | null
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          assunto?: string
          competencia_id: string
          corpo?: string
          created_at?: string
          destinatarios?: string[]
          enviado_em?: string | null
          enviado_por?: string | null
          enviado_por_nome?: string | null
          id?: string
          participante_id: string
          processo_sei_link?: string | null
          processo_sei_numero?: string | null
          updated_at?: string
        }
        Update: {
          assunto?: string
          competencia_id?: string
          corpo?: string
          created_at?: string
          destinatarios?: string[]
          enviado_em?: string | null
          enviado_por?: string | null
          enviado_por_nome?: string | null
          id?: string
          participante_id?: string
          processo_sei_link?: string | null
          processo_sei_numero?: string | null
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "pvh_notificacoes_email_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "pvh_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_notificacoes_email_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: true
            referencedRelation: "pvh_participantes"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_pagamentos: {
        Row: {
          competencia_id: string
          comprovante_sei_link: string | null
          comprovante_sei_numero: string | null
          created_at: string
          created_by: string | null
          data_pagamento: string | null
          data_programacao: string | null
          id: string
          participante_id: string
          programacao_sei_link: string | null
          programacao_sei_numero: string | null
          updated_at: string
          valor_pago: number | null
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          comprovante_sei_link?: string | null
          comprovante_sei_numero?: string | null
          created_at?: string
          created_by?: string | null
          data_pagamento?: string | null
          data_programacao?: string | null
          id?: string
          participante_id: string
          programacao_sei_link?: string | null
          programacao_sei_numero?: string | null
          updated_at?: string
          valor_pago?: number | null
        }
        Update: {
          competencia_id?: string
          comprovante_sei_link?: string | null
          comprovante_sei_numero?: string | null
          created_at?: string
          created_by?: string | null
          data_pagamento?: string | null
          data_programacao?: string | null
          id?: string
          participante_id?: string
          programacao_sei_link?: string | null
          programacao_sei_numero?: string | null
          updated_at?: string
          valor_pago?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "pvh_pagamentos_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "pvh_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_pagamentos_participante_id_fkey"
            columns: ["participante_id"]
            isOneToOne: false
            referencedRelation: "pvh_participantes"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_participantes: {
        Row: {
          competencia_id: string
          config_origem_id: string | null
          cr_dotacao: string | null
          created_at: string
          exige_prestacao_contas: boolean
          fonte_recurso: string | null
          id: string
          natureza_despesa: string | null
          notificar_email: boolean
          prazo_prestacao_contas_dias: number | null
          prestador_id: string
          processo_empenho_sei: string | null
          processo_subempenho_sei: string | null
          updated_at: string
          valor_estadual: number | null
          valor_municipal: number | null
          valor_pago: number
        }
        ComputedFields: never
        Insert: {
          competencia_id: string
          config_origem_id?: string | null
          cr_dotacao?: string | null
          created_at?: string
          exige_prestacao_contas?: boolean
          fonte_recurso?: string | null
          id?: string
          natureza_despesa?: string | null
          notificar_email?: boolean
          prazo_prestacao_contas_dias?: number | null
          prestador_id: string
          processo_empenho_sei?: string | null
          processo_subempenho_sei?: string | null
          updated_at?: string
          valor_estadual?: number | null
          valor_municipal?: number | null
          valor_pago?: number
        }
        Update: {
          competencia_id?: string
          config_origem_id?: string | null
          cr_dotacao?: string | null
          created_at?: string
          exige_prestacao_contas?: boolean
          fonte_recurso?: string | null
          id?: string
          natureza_despesa?: string | null
          notificar_email?: boolean
          prazo_prestacao_contas_dias?: number | null
          prestador_id?: string
          processo_empenho_sei?: string | null
          processo_subempenho_sei?: string | null
          updated_at?: string
          valor_estadual?: number | null
          valor_municipal?: number | null
          valor_pago?: number
        }
        Relationships: [
          {
            foreignKeyName: "pvh_participantes_competencia_id_fkey"
            columns: ["competencia_id"]
            isOneToOne: false
            referencedRelation: "pvh_competencias"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_participantes_config_origem_id_fkey"
            columns: ["config_origem_id"]
            isOneToOne: false
            referencedRelation: "pvh_prestador_config"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_participantes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_prestador_config: {
        Row: {
          ativo: boolean
          cr_dotacao: string | null
          created_at: string
          created_by: string | null
          exige_prestacao_contas: boolean
          fonte_recurso: string | null
          id: string
          natureza_despesa: string | null
          notificar_email: boolean
          observacao: string | null
          prazo_prestacao_contas_dias: number | null
          prestador_id: string
          processo_empenho_sei: string | null
          processo_subempenho_sei: string | null
          updated_at: string
          vigencia_fim: string | null
          vigencia_inicio: string
        }
        ComputedFields: never
        Insert: {
          ativo?: boolean
          cr_dotacao?: string | null
          created_at?: string
          created_by?: string | null
          exige_prestacao_contas?: boolean
          fonte_recurso?: string | null
          id?: string
          natureza_despesa?: string | null
          notificar_email?: boolean
          observacao?: string | null
          prazo_prestacao_contas_dias?: number | null
          prestador_id: string
          processo_empenho_sei?: string | null
          processo_subempenho_sei?: string | null
          updated_at?: string
          vigencia_fim?: string | null
          vigencia_inicio: string
        }
        Update: {
          ativo?: boolean
          cr_dotacao?: string | null
          created_at?: string
          created_by?: string | null
          exige_prestacao_contas?: boolean
          fonte_recurso?: string | null
          id?: string
          natureza_despesa?: string | null
          notificar_email?: boolean
          observacao?: string | null
          prazo_prestacao_contas_dias?: number | null
          prestador_id?: string
          processo_empenho_sei?: string | null
          processo_subempenho_sei?: string | null
          updated_at?: string
          vigencia_fim?: string | null
          vigencia_inicio?: string
        }
        Relationships: [
          {
            foreignKeyName: "pvh_prestador_config_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_processos_anuais: {
        Row: {
          ano: number
          ativo: boolean
          created_at: string
          created_by: string | null
          descricao: string | null
          id: string
          link_sei: string | null
          numero_sei: string
          prestador_id: string
          tipo: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          ano: number
          ativo?: boolean
          created_at?: string
          created_by?: string | null
          descricao?: string | null
          id?: string
          link_sei?: string | null
          numero_sei: string
          prestador_id: string
          tipo: string
          updated_at?: string
        }
        Update: {
          ano?: number
          ativo?: boolean
          created_at?: string
          created_by?: string | null
          descricao?: string | null
          id?: string
          link_sei?: string | null
          numero_sei?: string
          prestador_id?: string
          tipo?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "pvh_processos_anuais_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_subempenho_assinaturas: {
        Row: {
          assinado_em: string
          assinante_nome: string
          cargo: string
          codigo_sei: string | null
          created_at: string
          documento_tipo: string
          id: string
          motivo_revogacao: string | null
          registrado_por: string | null
          registrado_por_nome: string | null
          revogado_em: string | null
          revogado_por: string | null
          revogado_por_nome: string | null
          slot: string
          subempenho_id: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          assinado_em?: string
          assinante_nome: string
          cargo: string
          codigo_sei?: string | null
          created_at?: string
          documento_tipo: string
          id?: string
          motivo_revogacao?: string | null
          registrado_por?: string | null
          registrado_por_nome?: string | null
          revogado_em?: string | null
          revogado_por?: string | null
          revogado_por_nome?: string | null
          slot: string
          subempenho_id: string
          updated_at?: string
        }
        Update: {
          assinado_em?: string
          assinante_nome?: string
          cargo?: string
          codigo_sei?: string | null
          created_at?: string
          documento_tipo?: string
          id?: string
          motivo_revogacao?: string | null
          registrado_por?: string | null
          registrado_por_nome?: string | null
          revogado_em?: string | null
          revogado_por?: string | null
          revogado_por_nome?: string | null
          slot?: string
          subempenho_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "pvh_subempenho_assinaturas_subempenho_id_fkey"
            columns: ["subempenho_id"]
            isOneToOne: false
            referencedRelation: "pvh_subempenhos"
            referencedColumns: ["id"]
          },
        ]
      }
      pvh_subempenhos: {
        Row: {
          alocacao_id: string
          created_at: string
          created_by: string | null
          id: string
          movimento_liquidacao_data: string | null
          movimento_liquidacao_encaminhado_em: string | null
          movimento_liquidacao_encaminhado_por: string | null
          movimento_liquidacao_encaminhado_por_nome: string | null
          movimento_liquidacao_encaminhado_sefaz: boolean
          movimento_liquidacao_sei_link: string | null
          movimento_liquidacao_sei_numero: string | null
          movimento_subempenho_data: string | null
          movimento_subempenho_sei_link: string | null
          movimento_subempenho_sei_numero: string | null
          numero_subempenho: string | null
          observacao: string | null
          processo_anual_id: string | null
          programacao_pagamento_data: string | null
          programacao_pagamento_sei_link: string | null
          programacao_pagamento_sei_numero: string | null
          solicitacao_data: string | null
          solicitacao_sei_link: string | null
          solicitacao_sei_numero: string | null
          updated_at: string
          valor: number
        }
        ComputedFields: never
        Insert: {
          alocacao_id: string
          created_at?: string
          created_by?: string | null
          id?: string
          movimento_liquidacao_data?: string | null
          movimento_liquidacao_encaminhado_em?: string | null
          movimento_liquidacao_encaminhado_por?: string | null
          movimento_liquidacao_encaminhado_por_nome?: string | null
          movimento_liquidacao_encaminhado_sefaz?: boolean
          movimento_liquidacao_sei_link?: string | null
          movimento_liquidacao_sei_numero?: string | null
          movimento_subempenho_data?: string | null
          movimento_subempenho_sei_link?: string | null
          movimento_subempenho_sei_numero?: string | null
          numero_subempenho?: string | null
          observacao?: string | null
          processo_anual_id?: string | null
          programacao_pagamento_data?: string | null
          programacao_pagamento_sei_link?: string | null
          programacao_pagamento_sei_numero?: string | null
          solicitacao_data?: string | null
          solicitacao_sei_link?: string | null
          solicitacao_sei_numero?: string | null
          updated_at?: string
          valor: number
        }
        Update: {
          alocacao_id?: string
          created_at?: string
          created_by?: string | null
          id?: string
          movimento_liquidacao_data?: string | null
          movimento_liquidacao_encaminhado_em?: string | null
          movimento_liquidacao_encaminhado_por?: string | null
          movimento_liquidacao_encaminhado_por_nome?: string | null
          movimento_liquidacao_encaminhado_sefaz?: boolean
          movimento_liquidacao_sei_link?: string | null
          movimento_liquidacao_sei_numero?: string | null
          movimento_subempenho_data?: string | null
          movimento_subempenho_sei_link?: string | null
          movimento_subempenho_sei_numero?: string | null
          numero_subempenho?: string | null
          observacao?: string | null
          processo_anual_id?: string | null
          programacao_pagamento_data?: string | null
          programacao_pagamento_sei_link?: string | null
          programacao_pagamento_sei_numero?: string | null
          solicitacao_data?: string | null
          solicitacao_sei_link?: string | null
          solicitacao_sei_numero?: string | null
          updated_at?: string
          valor?: number
        }
        Relationships: [
          {
            foreignKeyName: "pvh_subempenhos_alocacao_id_fkey"
            columns: ["alocacao_id"]
            isOneToOne: false
            referencedRelation: "pvh_empenho_alocacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "pvh_subempenhos_processo_anual_id_fkey"
            columns: ["processo_anual_id"]
            isOneToOne: false
            referencedRelation: "pvh_processos_anuais"
            referencedColumns: ["id"]
          },
        ]
      }
      revisoes_empenho: {
        Row: {
          autor_id: string | null
          autor_nome: string | null
          created_at: string
          decisao: string
          id: string
          justificativa: string | null
          lancamento_id: string
        }
        ComputedFields: never
        Insert: {
          autor_id?: string | null
          autor_nome?: string | null
          created_at?: string
          decisao: string
          id?: string
          justificativa?: string | null
          lancamento_id: string
        }
        Update: {
          autor_id?: string | null
          autor_nome?: string | null
          created_at?: string
          decisao?: string
          id?: string
          justificativa?: string | null
          lancamento_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "revisoes_empenho_lancamento_id_fkey"
            columns: ["lancamento_id"]
            isOneToOne: false
            referencedRelation: "lancamentos_pagamento"
            referencedColumns: ["id"]
          },
        ]
      }
      sistema_config: {
        Row: {
          chave: string
          descricao: string | null
          updated_at: string
          valor: string
        }
        ComputedFields: never
        Insert: {
          chave: string
          descricao?: string | null
          updated_at?: string
          valor: string
        }
        Update: {
          chave?: string
          descricao?: string | null
          updated_at?: string
          valor?: string
        }
        Relationships: []
      }
      sla_config: {
        Row: {
          created_at: string
          data_limite_mensal: number | null
          descricao: string | null
          dias_uteis_prazo: number | null
          id: string
          parametro_nome: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          data_limite_mensal?: number | null
          descricao?: string | null
          dias_uteis_prazo?: number | null
          id?: string
          parametro_nome: string
          updated_at?: string
        }
        Update: {
          created_at?: string
          data_limite_mensal?: number | null
          descricao?: string | null
          dias_uteis_prazo?: number | null
          id?: string
          parametro_nome?: string
          updated_at?: string
        }
        Relationships: []
      }
      termos_aditivos: {
        Row: {
          convenio_id: string
          created_at: string
          data_assinatura: string | null
          id: string
          identificador: string
          link_extrato_sei: string | null
          link_termo_sei: string | null
          numero_sei: string | null
          numero_sei_extrato: string | null
          objeto: string | null
          updated_at: string
          valor_total: number | null
          vigencia_fim: string | null
          vigencia_inicio: string | null
        }
        ComputedFields: never
        Insert: {
          convenio_id: string
          created_at?: string
          data_assinatura?: string | null
          id?: string
          identificador: string
          link_extrato_sei?: string | null
          link_termo_sei?: string | null
          numero_sei?: string | null
          numero_sei_extrato?: string | null
          objeto?: string | null
          updated_at?: string
          valor_total?: number | null
          vigencia_fim?: string | null
          vigencia_inicio?: string | null
        }
        Update: {
          convenio_id?: string
          created_at?: string
          data_assinatura?: string | null
          id?: string
          identificador?: string
          link_extrato_sei?: string | null
          link_termo_sei?: string | null
          numero_sei?: string | null
          numero_sei_extrato?: string | null
          objeto?: string | null
          updated_at?: string
          valor_total?: number | null
          vigencia_fim?: string | null
          vigencia_inicio?: string | null
        }
        Relationships: [
          {
            foreignKeyName: "termos_aditivos_convenio_id_fkey"
            columns: ["convenio_id"]
            isOneToOne: false
            referencedRelation: "convenios"
            referencedColumns: ["id"]
          },
        ]
      }
      user_roles: {
        Row: {
          created_at: string
          id: string
          role: Database["public"]["Enums"]["app_role"]
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: string
          role: Database["public"]["Enums"]["app_role"]
          user_id: string
        }
        Update: {
          created_at?: string
          id?: string
          role?: Database["public"]["Enums"]["app_role"]
          user_id?: string
        }
        Relationships: []
      }
    }
    Views: {
      emenda_f_competencias_painel: {
        Row: {
          competencia: string | null
          competencia_id: string | null
          compromissos_novos: number | null
          declarada_sem_execucao: boolean | null
          documentos_legados: number | null
          documentos_legados_pendentes: number | null
          documentos_novos_pendentes: number | null
          emenda_id: string | null
          encerramento_link_sei: string | null
          encerramento_numero_sei: string | null
          lancamento_id: string | null
          liberado_legado: number | null
          pago_legado: number | null
          pago_liquido_novo: number | null
          parcela_convenio: number | null
          situacao_competencia: string | null
          subempenhos_ativos: number | null
          subempenhos_confirmados: number | null
          subempenhos_nao_conciliados: number | null
          subempenhos_pendentes: number | null
          valor_distribuido: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_lancamento_meses_competencia_id_emenda_id_fkey"
            columns: ["competencia_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_competencias"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamento_meses_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
        ]
      }
      emenda_f_emenda_painel: {
        Row: {
          competencias_pendentes: number | null
          compromissos_financeiros: number | null
          emenda_id: string | null
          lancamentos_sem_ne: number | null
          nes_conciliadas: number | null
          nes_pendentes: number | null
          nes_total: number | null
          numero_emenda: string | null
          pago_liquido: number | null
          saldo_pagamentos_pendente: number | null
          saldo_por_anular: number | null
          subempenhos_nao_conciliados: number | null
          totalmente_conciliada: boolean | null
          valor_total_anulado: number | null
          valor_total_ne: number | null
        }
        ComputedFields: never
        Relationships: []
      }
      emenda_f_ne_painel: {
        Row: {
          anulacao_documental_pendente: boolean | null
          competencias_executadas: number | null
          competencias_pendentes: number | null
          competencias_sem_execucao: number | null
          compromissos_novos: number | null
          conciliacao_link_sei: string | null
          conciliacao_numero_sei: string | null
          conciliacao_vigente_id: string | null
          conciliada: boolean | null
          distribuido_competencias: number | null
          documentos_pendentes: number | null
          emenda_id: string | null
          exercicio_ne: number | null
          fase_i_ativa: boolean | null
          lancamento_id: string | null
          liberacoes_legadas: number | null
          modelo_financeiro: string | null
          ne_documental_pendente: boolean | null
          ne_liquida: number | null
          numero_ne: string | null
          pago_legado: number | null
          pago_liquido_novo: number | null
          pronta_conciliar: boolean | null
          saldo_a_anular_fechamento: number | null
          saldo_de_pagamentos_pendentes: number | null
          saldo_disponivel_anular: number | null
          solicitacao_id: string | null
          status_ne: string | null
          subempenhos_confirmados_valor: number | null
          subempenhos_nao_conciliados: number | null
          subempenhos_pendentes: number | null
          total_anulado: number | null
          total_competencias: number | null
          valor_ne_emitida: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_h_legado_conferencia: {
        Row: {
          competencia_id: string | null
          contexto: string | null
          elegivel_conversao_automatica: boolean | null
          emenda_id: string | null
          lancamento_id: string | null
          link_sei: string | null
          numero_sei: string | null
          orientacao: string | null
          origem: string | null
          origem_id: string | null
          situacao_evidencia: string | null
          tem_ato_financeiro: boolean | null
          tem_relacao_original: boolean | null
          valor_referencia: number | null
        }
        ComputedFields: never
        Relationships: []
      }
      emenda_l3_cancelamentos_painel: {
        Row: {
          data_documento: string | null
          emenda_id: string | null
          id: string | null
          link_sei: string | null
          motivo: string | null
          numero_sei: string | null
          registrado_em: string | null
          registrado_por: string | null
          snapshot_anterior: Json | null
          subempenho_id: string | null
          substituicao_chave: string | null
          substituto_id: string | null
          substituto_sequencia: number | null
          tipo: string | null
          valor_anterior: number | null
          valor_substituto: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_subempenho_cancelament_emenda_id_substituicao_chave_fkey"
            columns: ["emenda_id", "substituicao_chave"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["emenda_id", "chave_idempotencia"]
          },
          {
            foreignKeyName: "emenda_subempenho_cancelamentos_subempenho_id_emenda_id_fkey"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_l3b_recuperacao_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_cancelamentos_subempenho_id_emenda_id_fkey"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_subempenhos_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_subempenho_cancelamentos_subempenho_id_emenda_id_fkey"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_l3b_recuperacao_painel: {
        Row: {
          apto: boolean | null
          conciliado: boolean | null
          emenda_id: string | null
          historico: boolean | null
          lancamento_id: string | null
          legado: boolean | null
          parcelas_pendentes: number | null
          quantidade_parcelas: number | null
          subempenho_id: string | null
          valor_devolvido: number | null
          valor_estornado: number | null
          valor_pago_bruto: number | null
          valor_pago_liquido: number | null
          valor_programado: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_sub_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_sub_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
        ]
      }
      emenda_l4_conciliacoes_vigentes: {
        Row: {
          competencia_total: number | null
          competencias_sem_execucao: number | null
          conferido_em: string | null
          conferido_por: string | null
          emenda_id: string | null
          id: string | null
          lancamento_id: string | null
          link_sei: string | null
          modelo_financeiro: string | null
          numero_sei: string | null
          solicitacao_id: string | null
          total_anulado: number | null
          total_comprometido: number | null
          total_distribuido: number | null
          total_liberado: number | null
          total_pago: number | null
          total_pago_liquido: number | null
          valor_ne: number | null
        }
        ComputedFields: never
        Insert: {
          competencia_total?: number | null
          competencias_sem_execucao?: number | null
          conferido_em?: string | null
          conferido_por?: string | null
          emenda_id?: string | null
          id?: string | null
          lancamento_id?: string | null
          link_sei?: string | null
          modelo_financeiro?: string | null
          numero_sei?: string | null
          solicitacao_id?: string | null
          total_anulado?: number | null
          total_comprometido?: number | null
          total_distribuido?: number | null
          total_liberado?: number | null
          total_pago?: number | null
          total_pago_liquido?: number | null
          valor_ne?: number | null
        }
        Update: {
          competencia_total?: number | null
          competencias_sem_execucao?: number | null
          conferido_em?: string | null
          conferido_por?: string | null
          emenda_id?: string | null
          id?: string | null
          lancamento_id?: string | null
          link_sei?: string | null
          modelo_financeiro?: string | null
          numero_sei?: string | null
          solicitacao_id?: string | null
          total_anulado?: number | null
          total_comprometido?: number | null
          total_distribuido?: number | null
          total_liberado?: number | null
          total_pago?: number | null
          total_pago_liquido?: number | null
          valor_ne?: number | null
        }
        Relationships: [
          {
            foreignKeyName: "emenda_conciliacoes_ne_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_lancamento_id_emenda_id_fkey"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["solicitacao_id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_conciliacoes_ne_solicitacao_id_fkey"
            columns: ["solicitacao_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["solicitacao_id"]
          },
        ]
      }
      emenda_ne_competencias_painel: {
        Row: {
          atualizado_em: string | null
          competencia: string | null
          competencia_id: string | null
          comprometido_competencia: number | null
          emenda_id: string | null
          exercicio_ne: number | null
          id: string | null
          lancamento_id: string | null
          motivo_revisao: string | null
          numero_ne: string | null
          ordem: number | null
          parcela_convenio: number | null
          registrado_em: string | null
          saldo_competencia: number | null
          solicitacao_id: string | null
          solicitado_pendente: number | null
          status: string | null
          subempenhado_confirmado: number | null
          valor_alocado: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_ne_comp_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_lancamento_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_lancamento_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_lancamento_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_lancamento_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_mes_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_competencias_painel"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_mes_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamento_meses"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_ne_comp_ne_fk"
            columns: ["solicitacao_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_ne_painel: {
        Row: {
          competencias_distribuidas: number | null
          competencias_previstas: number | null
          compromissos_novos: number | null
          emenda_id: string | null
          exercicio_ne: number | null
          lancamento_id: string | null
          liberacoes_legadas: number | null
          modelo_financeiro: string | null
          ne_liquida: number | null
          numero_ne: string | null
          pagamentos_vinculados: number | null
          periodicidade: string | null
          saldo_a_distribuir: number | null
          saldo_ne_a_comprometer: number | null
          solicitacao_id: string | null
          status_ne: string | null
          total_anulado: number | null
          total_solicitado_pendente: number | null
          total_subempenhado: number | null
          valor_distribuido: number | null
          valor_ne_emitida: number | null
          valor_solicitado: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emenda_pagamento_parcelas_painel: {
        Row: {
          competencia_id: string | null
          comprovante_data_documento: string | null
          comprovante_id: string | null
          comprovante_link_sei: string | null
          comprovante_link_sei_original: string | null
          comprovante_numero_sei: string | null
          comprovante_numero_sei_original: string | null
          comprovante_registrado_em: string | null
          data_pagamento: string | null
          data_prevista: string | null
          emenda_id: string | null
          id: string | null
          lancamento_id: string | null
          programacao_data_documento: string | null
          programacao_id: string | null
          programacao_link_sei: string | null
          programacao_link_sei_original: string | null
          programacao_numero_sei: string | null
          programacao_numero_sei_original: string | null
          programacao_registrada_em: string | null
          registrado_em: string | null
          retificacoes_documentais: number | null
          saldo_programacao_pendente: number | null
          sequencia: number | null
          situacao_parcela: string | null
          solicitacao_id: string | null
          subempenho_id: string | null
          tipo_programacao: string | null
          valor_devolvido: number | null
          valor_estornado: number | null
          valor_pago_bruto: number | null
          valor_pago_liquido: number | null
          valor_programado: number | null
          valor_subempenhado: number | null
          versao_programacao: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_pag_parc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_l3b_recuperacao_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_pag_parc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_subempenhos_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_pag_parc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_competencia_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_competencias_painel"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_sub_competencia_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamento_meses"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
        ]
      }
      emenda_pagamento_subempenhos_painel: {
        Row: {
          competencia_id: string | null
          conciliacao_link_sei: string | null
          conciliacao_numero_sei: string | null
          conciliacao_registrada_em: string | null
          conciliado: boolean | null
          emenda_id: string | null
          lancamento_id: string | null
          programado_nao_pago: number | null
          quantidade_parcelas: number | null
          saldo_a_pagar: number | null
          saldo_a_programar: number | null
          sequencia_subempenho: number | null
          situacao_pagamento: string | null
          solicitacao_id: string | null
          status_subempenho: string | null
          subempenho_id: string | null
          ultimo_evento_conciliacao: string | null
          valor_devolvido: number | null
          valor_estornado: number | null
          valor_pago_bruto: number | null
          valor_pago_liquido: number | null
          valor_programado: number | null
          valor_solicitado: number | null
          valor_subempenhado: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_sub_competencia_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_competencias_painel"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_sub_competencia_fk"
            columns: ["lancamento_id", "competencia_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamento_meses"
            referencedColumns: ["lancamento_id", "competencia_id"]
          },
          {
            foreignKeyName: "emenda_sub_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_sub_emenda_fk"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_lancamentos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_ne_painel"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_lancamento_emenda_fk"
            columns: ["lancamento_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_resumo"
            referencedColumns: ["lancamento_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_ne_fk"
            columns: ["solicitacao_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_solicitacoes"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_subempenho_documentos_painel: {
        Row: {
          assinaturas_conferidas: number | null
          concluido_em: string | null
          conclusao_id: string | null
          confirmado_em: string | null
          data_documento: string | null
          data_encaminhamento: string | null
          destino_encaminhamento: string | null
          emenda_id: string | null
          encaminhamento_id: string | null
          encaminhamento_link_sei: string | null
          encaminhamento_numero_sei: string | null
          exige_encaminhamento: boolean | null
          grupos_obrigatorios: string[] | null
          grupos_pendentes: string[] | null
          id: string | null
          link_sei: string | null
          matriz_versao: number | null
          numero_sei: string | null
          politica_id: string | null
          reconferencia_pendente: boolean | null
          referencia_sei: string | null
          registrado_em: string | null
          revisao_de_concluida: boolean | null
          revisao_documental: number | null
          status_documental: string | null
          status_resultante: string | null
          subempenho_id: string | null
          tipo: string | null
          valor_documentado: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_sub_doc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_l3b_recuperacao_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_doc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_pagamento_subempenhos_painel"
            referencedColumns: ["subempenho_id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_doc_sub_fk"
            columns: ["subempenho_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenhos"
            referencedColumns: ["id", "emenda_id"]
          },
          {
            foreignKeyName: "emenda_sub_documento_politica_fk"
            columns: ["politica_id", "emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_subempenho_matrizes"
            referencedColumns: ["id", "emenda_id"]
          },
        ]
      }
      emenda_subempenho_resumo: {
        Row: {
          emenda_id: string | null
          exercicio_ne: number | null
          lancamento_id: string | null
          modelo_financeiro: string | null
          numero_ne: string | null
          quantidade_subempenhos: number | null
          saldo_ne_a_comprometer: number | null
          solicitacao_id: string | null
          status_lancamento: string | null
          total_anulado: number | null
          total_comprometido_novo: number | null
          total_liberado_legado: number | null
          total_pago_vinculado: number | null
          total_solicitado_pendente: number | null
          total_subempenhado_confirmado: number | null
          valor_ne_emitida: number | null
          valor_solicitado_ne: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emenda_f_emenda_painel"
            referencedColumns: ["emenda_id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "emenda_lancamentos_emenda_id_fkey"
            columns: ["emenda_id"]
            isOneToOne: false
            referencedRelation: "emendas_resumo"
            referencedColumns: ["id"]
          },
        ]
      }
      emendas_resumo: {
        Row: {
          exercicio: number | null
          id: string | null
          numero: string | null
          prestador_id: string | null
          saldo_disponivel: number | null
          situacao: string | null
          total_ajustes: number | null
          valor_autorizado_inicial: number | null
          valor_autorizado_vigente: number | null
          valor_empenhado: number | null
          valor_rendimento: number | null
          valor_reservado: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "emendas_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
      piso_ne_compartilhadas: {
        Row: {
          competencia_anulacao_id: string | null
          competencias: string[] | null
          numero: string | null
          origem_id: string | null
          prestador_id: string | null
          qtd_vinculos: number | null
          saldo_bruto: number | null
          saldo_disponivel: number | null
          total_anulado: number | null
          total_subempenhado: number | null
          valor_empenhado: number | null
        }
        ComputedFields: never
        Relationships: [
          {
            foreignKeyName: "piso_participantes_prestador_id_fkey"
            columns: ["prestador_id"]
            isOneToOne: false
            referencedRelation: "prestadores"
            referencedColumns: ["id"]
          },
        ]
      }
    }
    Functions: {
      aplicar_retencao_logs: {
        Args: Record<PropertyKey, never>
        Returns: {
          logs_removidos: number
          notificacoes_removidas: number
        }[]
      }
      cacon_confirmar_extracao: {
        Args: { p_competencia: string }
        Returns: undefined
      }
      cacon_registrar_falha_extracao: {
        Args: {
          p_arquivo: string
          p_competencia: string
          p_erro: string
          p_sha256: string
        }
        Returns: undefined
      }
      cacon_salvar_conferencia_manual: {
        Args: { p_competencia: string; p_dados: Json }
        Returns: undefined
      }
      ec_aplicar_integracao: {
        Args: {
          p_confirmo: boolean
          p_proposta: string
          p_valor_anterior: number
        }
        Returns: number
      }
      ec_arquivar_competencia: {
        Args: { p_comp: string; p_motivo: string }
        Returns: undefined
      }
      ec_atesto_escolher_fonte: {
        Args: {
          p_lanc: string
          p_motivo: string
          p_origem: string
          p_sei: string
          p_valor_anterior: number
        }
        Returns: number
      }
      ec_atualizar_observacao_competencia: {
        Args: { p_comp: string; p_motivo: string; p_observacao: string }
        Returns: undefined
      }
      ec_cancelar_proposta: {
        Args: { p_justificativa: string; p_proposta: string }
        Returns: undefined
      }
      ec_checklist_fechamento: { Args: { p_comp: string }; Returns: Json }
      ec_com_assinatura: {
        Args: { p_comp: string; p_ref: string; p_tipo: string }
        Returns: string
      }
      ec_com_marcar_envio: {
        Args: {
          p_assunto: string
          p_corpo: string
          p_ids: string[]
          p_protocolo: string
        }
        Returns: number
      }
      ec_com_reabrir: {
        Args: { p_id: string; p_motivo: string }
        Returns: number
      }
      ec_com_rotear: {
        Args: {
          p_comp: string
          p_destino: string
          p_motivo: string
          p_ref: string
          p_tipo: string
        }
        Returns: string
      }
      ec_conferir_item: { Args: { p_item: string }; Returns: undefined }
      ec_confirmar_limpeza_teste: {
        Args: { p_comp: string }
        Returns: undefined
      }
      ec_criar_competencia_vinculada: {
        Args: {
          p_cnes?: string
          p_convenio: string
          p_lanc: string
          p_prest: string
        }
        Returns: string
      }
      ec_decidir_item: {
        Args: {
          p_decisao: string
          p_item: string
          p_justificativa: string
          p_motivo_revisao?: string
          p_versao: number
        }
        Returns: number
      }
      ec_editar_competencia: {
        Args: {
          p_cnes: string
          p_comp: string
          p_convenio: string
          p_lanc: string
          p_motivo: string
          p_observacao: string
          p_prest: string
        }
        Returns: undefined
      }
      ec_encerrar: { Args: { p_comp: string }; Returns: number }
      ec_encerrar_seguro: {
        Args: {
          p_comp: string
          p_confirmo: boolean
          p_execucao: string
          p_justificativa: string
          p_sei: string
        }
        Returns: number
      }
      ec_excluir_competencia: {
        Args: { p_comp: string; p_motivo: string }
        Returns: undefined
      }
      ec_excluir_competencia_teste: {
        Args: { p_comp: string; p_confirmacao: string; p_motivo: string }
        Returns: Json
      }
      ec_fase5_autorizar: { Args: { p_comp: string }; Returns: undefined }
      ec_fase8_autorizar: {
        Args: {
          p_documento_sei: string
          p_justificativa: string
          p_prestador: string
        }
        Returns: undefined
      }
      ec_fase8_prontidao: { Args: { p_prestador: string }; Returns: Json }
      ec_fase8_registrar: {
        Args: {
          p_comp: string
          p_declaracao: boolean
          p_documento_sei: string
          p_financeiras: number
          p_funcionais: number
          p_html_sha: string
          p_justificativa: string
          p_manifesto_sha: string
          p_perfil: string
          p_react_sha: string
          p_verificacoes: Json
        }
        Returns: string
      }
      ec_fase8_revogar: {
        Args: { p_motivo: string; p_prestador: string }
        Returns: undefined
      }
      ec_fase8_verificacoes_ok: { Args: { p: Json }; Returns: boolean }
      ec_fpo_iniciar: {
        Args: {
          p_aih: string
          p_item: string
          p_justificativa: string
          p_valor: number
        }
        Returns: string
      }
      ec_fpo_mudar_etapa: {
        Args: {
          p_documento_sei: string
          p_etapa: number
          p_fluxo: string
          p_justificativa: string
          p_versao: number
        }
        Returns: number
      }
      ec_fpo_vincular_correcao: {
        Args: { p_correcao: string; p_fluxo: string; p_justificativa: string }
        Returns: undefined
      }
      ec_gerar_snapshot_fechamento: {
        Args: { p_comp: string }
        Returns: undefined
      }
      ec_importar_itens_local: {
        Args: {
          p_comp: string
          p_evidencias: Json
          p_itens: Json
          p_motor_versao: string
        }
        Returns: number
      }
      ec_importar_itens_processados: {
        Args: { p_arquivos: string[]; p_comp: string; p_itens: Json }
        Returns: number
      }
      ec_importar_itens_v2: {
        Args: {
          p_comp: string
          p_evidencias: Json
          p_itens: Json
          p_motor_versao: string
        }
        Returns: number
      }
      ec_incluir_correcao: {
        Args: {
          p_aihs: string[]
          p_comp: string
          p_fonte: string
          p_motivo: string
          p_origem: string
          p_referencia: string
          p_sei: string
          p_valor: number
        }
        Returns: string
      }
      ec_listar_lancamentos_disponiveis: {
        Args: Record<PropertyKey, never>
        Returns: {
          cnes_sugerido: string
          competencia: string
          convenio_id: string
          descricao: string
          lancamento_id: string
          nome_instituicao: string
          objeto: string
          parcela: string
          prestador_id: string
          valor_atestado: number
        }[]
      }
      ec_listar_parcelas_encontro: {
        Args: Record<PropertyKey, never>
        Returns: {
          cnes_institucional: string
          competencia: string
          convenio_id: string
          descricao: string
          encontro_id: string
          encontro_lancamento_id: string
          encontro_status: string
          lancamento_id: string
          nome_instituicao: string
          objeto: string
          parcela: string
          prestador_id: string
          valor_atestado: number
        }[]
      }
      ec_norma_cib_competencia: {
        Args: { p_competencia: string }
        Returns: string
      }
      ec_propor_integracao: {
        Args: {
          p_comp: string
          p_confirmo: boolean
          p_justificativa: string
          p_lancamento: string
          p_sei: string
          p_valor_anterior: number
        }
        Returns: string
      }
      ec_reabrir_controlado: {
        Args: { p_comp: string; p_motivo: string; p_sei: string }
        Returns: undefined
      }
      ec_restaurar_competencia: {
        Args: { p_comp: string; p_motivo: string }
        Returns: undefined
      }
      ec_resumo: { Args: { p_comp: string }; Returns: Json }
      ec_resumo_financeiro: { Args: { p_comp: string }; Returns: Json }
      ec_revisar_correcao: {
        Args: { p_id: string; p_justificativa: string; p_status: string }
        Returns: undefined
      }
      ec_validar_execucao_local: {
        Args: { p_comp: string }
        Returns: undefined
      }
      ec_validar_lancamento_elegivel: {
        Args: { p_convenio: string; p_lanc: string; p_prest: string }
        Returns: string
      }
      ec_valor_item: {
        Args: {
          p_categoria: string
          p_decisao: string
          p_esperado: number
          p_publicado: number
          p_situacao: string
        }
        Returns: number
      }
      ec_valor_item_documentado: {
        Args: {
          p_categoria: string
          p_decisao: string
          p_detalhe: Json
          p_esperado: number
          p_publicado: number
          p_situacao: string
        }
        Returns: number
      }
      ec_vincular_lancamento: {
        Args: {
          p_comp: string
          p_convenio: string
          p_justificativa: string
          p_lancamento: string
        }
        Returns: undefined
      }
      emenda_abrir_competencia: {
        Args: { p_competencia: string; p_emenda: string }
        Returns: string
      }
      emenda_anular_residual: {
        Args: {
          p_justificativa: string
          p_lancamento: string
          p_link_sei: string
          p_numero_sei: string
          p_valor: number
        }
        Returns: string
      }
      emenda_cancelar_solicitacao: {
        Args: { p_justificativa: string; p_solicitacao: string }
        Returns: string
      }
      emenda_conciliar_encerrar_ne: {
        Args: { p_lancamento: string; p_link_sei: string; p_numero_sei: string }
        Returns: string
      }
      emenda_conferir_assinatura: {
        Args: {
          p_lancamento: string
          p_link_sei: string
          p_nome: string
          p_numero_sei: string
          p_papel: string
        }
        Returns: string
      }
      emenda_confirmar_dotacao: {
        Args: {
          p_confirmado: boolean
          p_dotacao: string
          p_fonte: string
          p_lancamento: string
        }
        Returns: string
      }
      emenda_confirmar_envio_sefaz: {
        Args: { p_lancamento: string }
        Returns: string
      }
      emenda_editar_lancamento: {
        Args: {
          p_competencia: string
          p_lancamento: string
          p_parcela: number
          p_periodicidade: string
        }
        Returns: string
      }
      emenda_encerrar_competencia_sem_execucao: {
        Args: {
          p_competencia: string
          p_justificativa: string
          p_lancamento: string
          p_link: string
          p_numero: string
        }
        Returns: string
      }
      emenda_excluir_cadastro: { Args: { p_emenda: string }; Returns: string }
      emenda_excluir_lancamento: {
        Args: { p_lancamento: string }
        Returns: string
      }
      emenda_fluxo_assinar: {
        Args: {
          p_documento: string
          p_manual?: string
          p_papel: string
          p_signatario?: string
        }
        Returns: string
      }
      emenda_fluxo_assinaturas_ok: {
        Args: { p_documento: string }
        Returns: boolean
      }
      emenda_fluxo_enviar: { Args: { p_documento: string }; Returns: boolean }
      emenda_fluxo_finalizar_anulacao: {
        Args: { p_documento: string }
        Returns: string
      }
      emenda_fluxo_finalizar_ne: {
        Args: { p_lancamento: string }
        Returns: string
      }
      emenda_fluxo_finalizar_pagamento: {
        Args: { p_documento: string }
        Returns: string
      }
      emenda_fluxo_reabrir_ne: {
        Args: { p_lancamento: string }
        Returns: boolean
      }
      emenda_fluxo_reabrir_solicitacao: {
        Args: { p_lancamento: string }
        Returns: boolean
      }
      emenda_fluxo_registrar_aviso: {
        Args: { p_documento: string }
        Returns: string
      }
      emenda_fluxo_remover_assinatura: {
        Args: { p_assinatura: string }
        Returns: boolean
      }
      emenda_fluxo_salvar: {
        Args: {
          p_campo: string
          p_contexto: string
          p_lancamento: string
          p_valor: string
        }
        Returns: string
      }
      emenda_fluxo_validar: {
        Args: { p_contexto: string; p_lancamento: string }
        Returns: string
      }
      emenda_formalizar_lancamento: {
        Args: { p_lancamento: string }
        Returns: string
      }
      emenda_formalizar_solicitacao: {
        Args: {
          p_chave: string
          p_competencia: string
          p_emenda: string
          p_link_sei: string
          p_numero_sei: string
          p_periodicidade: string
          p_valor: number
        }
        Returns: string
      }
      emenda_iniciar_lancamento: {
        Args: {
          p_chave: string
          p_competencia: string
          p_emenda: string
          p_parcela: number
          p_periodicidade: string
        }
        Returns: string
      }
      emenda_invalidar_dotacao: {
        Args: { p_lancamento: string }
        Returns: boolean
      }
      emenda_k_confirmar_envio: {
        Args: {
          p_data: string
          p_documento: string
          p_link_sei: string
          p_numero_sei: string
        }
        Returns: boolean
      }
      emenda_k_documentar_rascunho: {
        Args: { p_subempenho: string; p_tipo: string; p_versao: number }
        Returns: string
      }
      emenda_k_matriz_institucional_homologar: {
        Args: {
          p_justificativa: string
          p_link_sei: string
          p_numero_sei: string
        }
        Returns: number
      }
      emenda_k_rascunho_salvar: {
        Args: {
          p_campos: Json
          p_subempenho: string
          p_tipo: string
          p_versao: number
        }
        Returns: number
      }
      emenda_k_resolver_matriz: {
        Args: { p_emenda: string; p_tipo: string }
        Returns: {
          ativa: boolean
          destino_encaminhamento: string | null
          emenda_id: string
          exige_encaminhamento: boolean
          grupos_obrigatorios: string[]
          grupos_opcionais: string[]
          homologada_em: string
          homologada_por: string
          id: string
          justificativa: string
          politica_institucional_id: string | null
          referencia_link_sei: string
          referencia_sei: string
          tipo: string
          versao: number
        }
        SetofOptions: {
          from: "*"
          to: "emenda_subempenho_matrizes"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      emenda_l_concluir_documento: {
        Args: { p_documento: string }
        Returns: boolean
      }
      emenda_l_concluir_interno: {
        Args: {
          p_documento_esperado: string
          p_subempenho: string
          p_tipo: string
        }
        Returns: boolean
      }
      emenda_l_retificar_link: {
        Args: {
          p_chave: string
          p_data_documento: string
          p_documento: string
          p_link_novo: string
          p_mesmo_documento: boolean
          p_motivo: string
          p_numero_sei: string
          p_versao_esperada: number
        }
        Returns: string
      }
      emenda_l_revisar_concluida: {
        Args: {
          p_chave: string
          p_confirmado: boolean
          p_data: string
          p_documento: string
          p_link: string
          p_motivo: string
          p_numero: string
          p_referencia_link: string
          p_referencia_sei: string
        }
        Returns: string
      }
      emenda_l_revisar_interno: {
        Args: {
          p_chave: string
          p_concluida: boolean
          p_confirmado: boolean
          p_data: string
          p_documento: string
          p_link: string
          p_motivo: string
          p_numero: string
          p_referencia_link: string
          p_referencia_sei: string
        }
        Returns: string
      }
      emenda_l_substituir_documento: {
        Args: {
          p_chave: string
          p_confirmado: boolean
          p_data: string
          p_documento: string
          p_link: string
          p_motivo: string
          p_numero: string
          p_referencia_link: string
          p_referencia_sei: string
        }
        Returns: string
      }
      emenda_l2b_pendente: { Args: { p_lancamento: string }; Returns: string }
      emenda_l3_cancelar_formal: {
        Args: {
          p_chave: string
          p_confirmado: boolean
          p_data: string
          p_link: string
          p_motivo: string
          p_numero: string
          p_subempenho: string
          p_valor_substituto: number
        }
        Returns: string
      }
      emenda_l3_tem_pagamentos: { Args: { p_sub: string }; Returns: boolean }
      emenda_l3_validar_cancelamento: {
        Args: {
          a: Omit<
            Database["public"]["Tables"]["emenda_subempenhos"]["Row"],
            Database["public"]["Tables"]["emenda_subempenhos"]["ComputedFields"]
          >
          n: Omit<
            Database["public"]["Tables"]["emenda_subempenhos"]["Row"],
            Database["public"]["Tables"]["emenda_subempenhos"]["ComputedFields"]
          >
        }
        Returns: undefined
      }
      emenda_l3b_cancelar_formal: {
        Args: {
          p_chave: string
          p_confirmado: boolean
          p_data: string
          p_link: string
          p_motivo: string
          p_numero: string
          p_subempenho: string
          p_valor_substituto: number
        }
        Returns: string
      }
      emenda_l3b_cancelar_interno: {
        Args: {
          p_chave: string
          p_confirmado: boolean
          p_data: string
          p_link: string
          p_motivo: string
          p_numero: string
          p_recuperacao: boolean
          p_subempenho: string
          p_valor_substituto: number
        }
        Returns: string
      }
      emenda_l3b_fotografia: { Args: { p_sub: string }; Returns: Json }
      emenda_l3b_regularizado: { Args: { p_sub: string }; Returns: boolean }
      emenda_l4_reabrir_ne: {
        Args: {
          p_chave: string
          p_conciliacao: string
          p_confirmado: boolean
          p_data: string
          p_link: string
          p_motivo: string
          p_numero: string
        }
        Returns: string
      }
      emenda_n_cadeia_v2: {
        Args: { p_emenda: string; p_lancamento: string }
        Returns: Json
      }
      emenda_n_dashboard_v2: { Args: { p_emendas: string[] }; Returns: Json }
      emenda_n_detalhe_v2: { Args: { p_emenda: string }; Returns: Json }
      emenda_n_execucao_v2: { Args: { p_emenda: string }; Returns: Json }
      emenda_n_historico_paginado: {
        Args: {
          p_antes_em: string
          p_antes_id: string
          p_emenda: string
          p_lancamento: string
          p_limite: number
        }
        Returns: {
          acao: string
          anterior: Json | null
          emenda_id: string
          id: string
          novo: Json | null
          ocorrido_em: string
          registro_id: string
          tabela: string
          usuario_id: string | null
        }[]
        SetofOptions: {
          from: "*"
          to: "emenda_historico"
          isOneToOne: false
          isSetofReturn: true
        }
      }
      emenda_n_lancamento_v2: {
        Args: { p_emenda: string; p_lancamento: string }
        Returns: Json
      }
      emenda_ne_competencia_cancelar: {
        Args: { p_distribuicao: string; p_motivo: string }
        Returns: boolean
      }
      emenda_ne_competencia_definir: {
        Args: {
          p_competencia: string
          p_justificativa?: string
          p_lancamento: string
          p_valor: number
        }
        Returns: string
      }
      emenda_pag_ajustar: {
        Args: {
          p_chave: string
          p_comprovante: string
          p_data_documento: string
          p_data_evento: string
          p_link_sei: string
          p_motivo: string
          p_numero_sei: string
          p_tipo: string
          p_valor: number
        }
        Returns: string
      }
      emenda_pag_comprovar: {
        Args: {
          p_chave: string
          p_data_documento: string
          p_data_pagamento: string
          p_link_sei: string
          p_numero_sei: string
          p_parcela: string
          p_valor: number
        }
        Returns: string
      }
      emenda_pag_conciliado: {
        Args: { p_subempenho: string }
        Returns: boolean
      }
      emenda_pag_conciliar: {
        Args: {
          p_chave: string
          p_data_evento: string
          p_evento: string
          p_link_sei: string
          p_motivo: string
          p_numero_sei: string
          p_subempenho: string
        }
        Returns: string
      }
      emenda_pag_exigir_aberto: { Args: { p_sub: string }; Returns: undefined }
      emenda_pag_pago_liquido_parcela: {
        Args: { p_parcela: string }
        Returns: number
      }
      emenda_pag_pago_liquido_sub: {
        Args: { p_subempenho: string }
        Returns: number
      }
      emenda_pag_parcela_criar: {
        Args: { p_chave: string; p_subempenho: string }
        Returns: string
      }
      emenda_pag_programar: {
        Args: {
          p_chave: string
          p_data_documento: string
          p_data_prevista: string
          p_link_sei: string
          p_motivo: string
          p_numero_sei: string
          p_parcela: string
          p_valor: number
        }
        Returns: string
      }
      emenda_pag_retificar: {
        Args: {
          p_ajuste: string
          p_chave: string
          p_comprovante: string
          p_data_documento: string
          p_link_sei: string
          p_motivo: string
          p_numero_sei: string
          p_programacao: string
        }
        Returns: string
      }
      emenda_pag_total_programado: {
        Args: { p_ignorar_parcela?: string; p_subempenho: string }
        Returns: number
      }
      emenda_parecer_financeiro: {
        Args: { p_comentario: string; p_desfecho: string; p_lancamento: string }
        Returns: string
      }
      emenda_reabrir_aprovacao: {
        Args: { p_lancamento: string }
        Returns: string
      }
      emenda_registrar_ajuste: {
        Args: {
          p_documento_sei_link: string
          p_documento_sei_numero: string
          p_emenda_id: string
          p_motivo: string
          p_variacao: number
        }
        Returns: number
      }
      emenda_registrar_bloco_pagamento: {
        Args: {
          p_data: string
          p_identificacao: string
          p_liberacao: string
          p_link: string
          p_numero: string
          p_valor: number
        }
        Returns: string
      }
      emenda_registrar_comprovante: {
        Args: {
          p_competencia: string
          p_descricao?: string
          p_lancamento: string
          p_link: string
          p_numero: string
          p_tipo: string
        }
        Returns: string
      }
      emenda_registrar_liberacao: {
        Args: {
          p_competencia: string
          p_data: string
          p_lancamento: string
          p_link: string
          p_numero: string
          p_tipo: string
          p_valor: number
        }
        Returns: string
      }
      emenda_registrar_ne: {
        Args: {
          p_exercicio: number
          p_link_sei: string
          p_numero_ne: string
          p_numero_sei: string
          p_solicitacao: string
          p_valor: number
        }
        Returns: string
      }
      emenda_registrar_ne_documental: {
        Args: {
          p_exercicio: number
          p_lancamento: string
          p_link_sei: string
          p_numero_ne: string
          p_numero_sei: string
          p_valor: number
        }
        Returns: string
      }
      emenda_remover_assinatura: {
        Args: { p_assinatura: string }
        Returns: boolean
      }
      emenda_salvar_etapa: {
        Args: {
          p_dotacao?: string
          p_etapa: string
          p_fonte?: string
          p_lancamento: string
          p_link_sei: string
          p_numero_sei: string
          p_valor?: number
        }
        Returns: string
      }
      emenda_salvar_etapa_documental: {
        Args: {
          p_etapa: string
          p_lancamento: string
          p_link_sei: string
          p_numero_sei: string
          p_valor?: number
        }
        Returns: string
      }
      emenda_selecionar_signatario: {
        Args: { p_lancamento: string; p_papel: string; p_signatario: string }
        Returns: string
      }
      emenda_sub_matriz_homologar: {
        Args: {
          p_destino: string
          p_emenda: string
          p_exige_encaminhamento: boolean
          p_grupos: string[]
          p_justificativa: string
          p_link_sei: string
          p_numero_sei: string
          p_tipo: string
        }
        Returns: string
      }
      emenda_sub_matriz_padrao_homologar: {
        Args: {
          p_emenda: string
          p_justificativa: string
          p_link_sei: string
          p_numero_sei: string
        }
        Returns: number
      }
      emenda_subempenho_assinar: {
        Args: {
          p_cargo: string
          p_data: string
          p_documento: string
          p_grupo: string
          p_link_sei: string
          p_numero_sei: string
          p_signatario: string
        }
        Returns: string
      }
      emenda_subempenho_cancelar_rascunho: {
        Args: { p_motivo: string; p_subempenho: string }
        Returns: boolean
      }
      emenda_subempenho_concluir_etapa: {
        Args: { p_subempenho: string; p_tipo: string }
        Returns: boolean
      }
      emenda_subempenho_criar: {
        Args: {
          p_chave: string
          p_competencia: string
          p_lancamento: string
          p_valor_solicitado: number
        }
        Returns: string
      }
      emenda_subempenho_documentar: {
        Args: {
          p_data: string
          p_link: string
          p_numero: string
          p_subempenho: string
          p_tipo: string
          p_valor_aviso?: number
        }
        Returns: string
      }
      emenda_subempenho_encaminhar: {
        Args: {
          p_data: string
          p_documento: string
          p_link_sei: string
          p_numero_sei: string
        }
        Returns: string
      }
      has_any_role: {
        Args: {
          _roles: Database["public"]["Enums"]["app_role"][]
          _user_id: string
        }
        Returns: boolean
      }
      has_role: {
        Args: {
          _role: Database["public"]["Enums"]["app_role"]
          _user_id: string
        }
        Returns: boolean
      }
      notificar_prestacao: {
        Args: {
          p_lancamento: string
          p_msg: string
          p_responsavel: string
          p_titulo: string
        }
        Returns: undefined
      }
      piso_p4_programar: { Args: { p_subempenho:string; p_decisao:string; p_valor:number; p_sei:string; p_link:string; p_data:string }; Returns:string }
      piso_p4_confirmar_pagamento: { Args: { p_evento:string; p_decisao:string; p_sei:string; p_link:string; p_data:string }; Returns:undefined }
      piso_p4_comunicar: { Args: { p_evento:string; p_decisao:string; p_sei:string; p_link:string; p_data:string; p_destinatarios:string[]; p_assunto:string; p_corpo:string }; Returns:undefined }
      piso_p4_propor_baixa: { Args:{p_comp:string;p_eventos:string[];p_residual:boolean;p_saldo:number;p_sei:string;p_link:string;p_data:string;p_justificativa:string};Returns:string }
      piso_p4_confirmar_baixa: { Args:{p_baixa:string;p_confirmo:boolean};Returns:undefined }
      piso_p4_cancelar_baixa: { Args:{p_baixa:string};Returns:undefined }
      piso_p4_estado: { Args: { p_competencia: string }; Returns: Json }
      piso_p3_autorizar_saldo: { Args: { p_competencia: string; p_manifestacao_em: string; p_decisao_anterior: string | null; p_distribuicao: Json; p_confirmo: boolean }; Returns: Json }
      piso_p3_reconferir_saldo: { Args: { p_competencia: string; p_decisao: string; p_justificativa: string }; Returns: undefined }
      piso_anulacao_envio_confirmado: {
        Args: { p_documento: string }
        Returns: boolean
      }
      piso_anulacao_quatro_assinaturas_ok: {
        Args: { p_documento: string }
        Returns: boolean
      }
      piso_aplicar_memoria_13_cnes: {
        Args: {
          p_arquivo: string
          p_autor: string
          p_competencia: string
          p_linhas: Json
        }
        Returns: number
      }
      piso_chave_competencia_ne: {
        Args: { p_competencia: string; p_exercicio: number; p_tipo: string }
        Returns: string
      }
      piso_etapa_doc: { Args: { p_tipo: string }; Returns: number }
      piso_excluir_subempenho: {
        Args: { p_subempenho_id: string }
        Returns: undefined
      }
      piso_marcar_reconferencia: {
        Args: { p_comp: string; p_etapa: number }
        Returns: undefined
      }
      piso_programacao_pagamento_pronta: {
        Args: { p_competencia: string }
        Returns: boolean
      }
      piso_saldo_anulavel_ne: { Args: { p_obrigacao: string }; Returns: number }
      piso_sincronizar_obrigacoes_conciliadas: {
        Args: { p_comp: string }
        Returns: undefined
      }
      piso_vincular_ne_compartilhada: {
        Args: { p_origem: string; p_participante: string }
        Returns: string
      }
      piso13_confirmar_calculo_cnes: {
        Args: { p_competencia: string }
        Returns: number
      }
      pvh_alocar_saldo_empenho: {
        Args: { p_empenho: string; p_participante: string }
        Returns: number
      }
      pvh_assinaturas_obrigatorias_empenho_ok: {
        Args: { p_empenho: string }
        Returns: boolean
      }
      pvh_concluir_etapa2: { Args: { p_comp: string }; Returns: undefined }
      pvh_concluir_etapa3: { Args: { p_comp: string }; Returns: undefined }
      pvh_concluir_etapa4: { Args: { p_comp: string }; Returns: undefined }
      pvh_concluir_etapa5: { Args: { p_comp: string }; Returns: undefined }
      pvh_concluir_etapa6: { Args: { p_comp: string }; Returns: undefined }
      pvh_confirmar_envio_solicitacao_aco: {
        Args: { p_empenho: string }
        Returns: undefined
      }
      pvh_confirmar_envio_solicitacao_empenho: {
        Args: { p_empenho: string }
        Returns: undefined
      }
      pvh_confirmar_movimento_liquidacao_sefaz: {
        Args: { p_subempenho: string }
        Returns: undefined
      }
      pvh_encerrar_competencia: {
        Args: { p_comp: string; p_conferido?: boolean }
        Returns: undefined
      }
      pvh_excluir_competencia: { Args: { p_comp: string }; Returns: undefined }
      pvh_excluir_empenho_orfao: {
        Args: { p_empenho: string }
        Returns: undefined
      }
      pvh_excluir_fluxo_empenho: {
        Args: { p_comp: string; p_empenho: string }
        Returns: undefined
      }
      pvh_marcar_reconferencia: {
        Args: { p_comp: string; p_etapa: number }
        Returns: undefined
      }
      pvh_marcar_reconferencia_etapa2_financeira: {
        Args: { p_comp: string }
        Returns: undefined
      }
      pvh_ne_competencia_elegivel: {
        Args: { p_competencia: string; p_empenho: string }
        Returns: boolean
      }
      pvh_preparar_etapa4: { Args: { p_comp: string }; Returns: undefined }
      pvh_reabrir_competencia: {
        Args: { p_comp: string; p_motivo: string }
        Returns: undefined
      }
      pvh_rebalancear_alocacoes_origem: {
        Args: { p_participante: string }
        Returns: undefined
      }
      pvh_reconferir_etapa2_por_comp: {
        Args: { p_comp: string }
        Returns: undefined
      }
      pvh_registrar_anulacao_residual: {
        Args: {
          p_confirmar_sem_uso_futuro: boolean
          p_data_anulacao: string
          p_empenho: string
          p_link_sei: string
          p_motivo: string
          p_numero_sei: string
          p_valor_contabil: number
        }
        Returns: Json
      }
      pvh_registrar_nota_empenho: {
        Args: {
          p_empenho: string
          p_link_sei: string
          p_numero_ne: string
          p_numero_sei: string
          p_participante: string
          p_valor_total: number
        }
        Returns: number
      }
      pvh_salvar_solicitacao_multicompetencia: {
        Args: {
          p_competencia: string
          p_cr: string
          p_data: string
          p_empenho: string
          p_fonte: string
          p_link_sei: string
          p_meses: string[]
          p_numero_sei: string
          p_participante: string
          p_processo_anual: string
          p_valor_solicitado: number
        }
        Returns: {
          ano: number
          cr_dotacao: string | null
          created_at: string
          created_by: string | null
          data_emissao: string | null
          fonte_recurso: string | null
          id: string
          natureza_despesa: string | null
          nota_empenho_sei_link: string | null
          nota_empenho_sei_numero: string | null
          numero_ne: string | null
          observacao: string | null
          prestador_id: string
          processo_anual_id: string | null
          solicitacao_competencia_id: string | null
          solicitacao_data: string | null
          solicitacao_enviada_aco: boolean
          solicitacao_enviada_aco_em: string | null
          solicitacao_enviada_aco_por: string | null
          solicitacao_enviada_aco_por_nome: string | null
          solicitacao_enviada_em: string | null
          solicitacao_enviada_por: string | null
          solicitacao_enviada_por_nome: string | null
          solicitacao_enviada_sefaz: boolean
          solicitacao_sei_link: string | null
          solicitacao_sei_numero: string | null
          status: string
          updated_at: string
          valor_solicitado: number | null
          valor_total: number | null
        }
        SetofOptions: {
          from: "*"
          to: "pvh_empenhos"
          isOneToOne: true
          isSetofReturn: false
        }
      }
      pvh_sincronizar_cobertura_competencia: {
        Args: { p_comp: string }
        Returns: Json
      }
      pvh_verificar_prazos_prestacao: {
        Args: Record<PropertyKey, never>
        Returns: number
      }
      registrar_assinatura_lote: {
        Args: {
          p_assinado_em: string
          p_bloco: string
          p_cargo: string
          p_confirmado: boolean
          p_link_sei: string
          p_nome: string
          p_registro: string
          p_slot: string
          p_tipo: string
        }
        Returns: Json
      }
      verificar_prazos_prestacao: {
        Args: Record<PropertyKey, never>
        Returns: number
      }
    }
    Enums: {
      app_role: "admin" | "acp" | "aco"
      etapa_processo:
        | "solicitacao_empenho"
        | "nota_empenho"
        | "solicitacao_anulacao"
        | "anulacao_executada"
      status_aco:
        | "aguardando_indicacao"
        | "aguardando_descontingenciamento"
        | "orcamento_disponivel"
        | "empenhado"
      status_convenio: "ativo" | "suspenso" | "encerrado"
      status_prestador: "ativo" | "inativo"
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {
      app_role: ["admin", "acp", "aco"],
      etapa_processo: [
        "solicitacao_empenho",
        "nota_empenho",
        "solicitacao_anulacao",
        "anulacao_executada",
      ],
      status_aco: [
        "aguardando_indicacao",
        "aguardando_descontingenciamento",
        "orcamento_disponivel",
        "empenhado",
      ],
      status_convenio: ["ativo", "suspenso", "encerrado"],
      status_prestador: ["ativo", "inativo"],
    },
  },
} as const
