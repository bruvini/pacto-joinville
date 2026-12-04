/** Valida formato de publicação, não autenticidade do conteúdo.
 * Não aceitar credenciais, portas explícitas, hosts aproximados ou redirecionadores.
 * O contrato correspondente no PostgreSQL é testado com o mesmo corpus.
 */
export function urlDouValida(entrada: string | null | undefined): boolean {
  const s = entrada?.trim() ?? "";
  if (!s || /[\s\\\u0000-\u001f\u007f]/.test(s)) return false;
  const bruto = /^https:\/\/([^/?#]+)(\/[^?#]*)(?:\?([^#]*))?(?:#([^#]*))?$/.exec(s);
  if (!bruto) return false;
  try {
    const url = new URL(s);
    const host = bruto[1].toLowerCase();
    if (url.protocol !== "https:" || url.hostname !== host ||
        url.username || url.password || url.port || url.pathname !== bruto[2]) return false;
    if (host === "www.in.gov.br" || host === "in.gov.br") {
      return url.pathname.startsWith("/web/dou/") && url.pathname.length > "/web/dou/".length &&
        !/(?:^|\/)\.{1,2}(?:\/|$)|%2e|%2f|%5c/i.test(url.pathname);
    }
    if (host !== "pesquisa.in.gov.br" || url.pathname !== "/imprensa/jsp/visualiza/index.jsp" || url.hash) return false;
    const partes = (bruto[3] ?? "").split("&");
    if (partes.length !== 3 || [...url.searchParams.keys()].length !== 3) return false;
    if (!partes.every(p => /^(?:jornal|pagina)=[1-9][0-9]{0,8}$/.test(p) ||
        /^data=[0-9]{2}(?:\/|%2[fF])[0-9]{2}(?:\/|%2[fF])[0-9]{4}$/.test(p))) return false;
    if (!["jornal","pagina","data"].every(k => url.searchParams.getAll(k).length === 1)) return false;
    const data = url.searchParams.get("data") ?? "";
    const [d,m,a] = data.split("/").map(Number);
    if (a < 1900 || a > 9999 || m < 1 || m > 12 || d < 1) return false;
    return d <= new Date(Date.UTC(a,m,0)).getUTCDate();
  } catch { return false; }
}
