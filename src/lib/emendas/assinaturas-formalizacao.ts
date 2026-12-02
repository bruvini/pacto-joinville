type Papel={papel:string};
export const gruposSolicitacaoCompletos=(a:ReadonlyArray<Papel>)=>[
 ["orcamentos"],["fiscal"],["gerencia_acp","gerencia_acp_coord"],["diretor_servicos"],["diretoria_financeira","diretoria_financeira_secretaria"]
].filter(g=>g.some(p=>a.some(x=>x.papel===p))).length;
export const assinaturaNeCompleta=(a:ReadonlyArray<Papel>)=>a.some(x=>x.papel==="sefaz")&&a.some(x=>x.papel==="financeira"||x.papel==="secretaria");
