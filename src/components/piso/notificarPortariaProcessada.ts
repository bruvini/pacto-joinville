import { toast } from "sonner";
export function notificarPortariaProcessada(dados: {joinville_localizada?:boolean;campos_nao_extraidos?:string[]}) {
  if (dados.joinville_localizada === false) {
    toast.warning("Metadados da publicação registrados. A linha de Joinville não foi extraída; a ausência no anexo ainda precisa de conferência humana.");
  } else if (dados.campos_nao_extraidos?.length) {
    toast.warning(`PDF processado. Confira manualmente: ${dados.campos_nao_extraidos.join(", ")}.`);
  } else {
    toast.success("Portaria GM/MS processada no servidor.");
  }
}
