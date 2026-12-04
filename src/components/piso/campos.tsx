import { useEffect, useState } from "react";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { CurrencyInput } from "@/components/inputs/CurrencyInput";
import { cn } from "@/lib/utils";

/** Campo que grava ao perder o foco (padrão do módulo Piso). */
export function CampoBlur({
  label,
  value,
  onSave,
  type = "text",
  disabled,
  invalid,
  hint,
  multiline,
  className,
  identity,
}: {
  label: string;
  value: any;
  onSave: (v: any) => void | boolean | Promise<void | boolean>;
  type?: "text" | "date" | "moeda" | "url" | "number";
  disabled?: boolean;
  invalid?: boolean;
  hint?: string;
  multiline?: boolean;
  className?: string;
  /** Identidade estável do campo (ex.: participante + coluna), evita reaproveitar rascunho entre registros. */
  identity?: string;
}) {
  const vazio = () => (type === "moeda" ? null : "");
  const [v, setV] = useState<any>(value ?? vazio());
  useEffect(() => setV(value ?? vazio()), [value, type, identity]);

  const commit = async (nv: any = v) => {
    const norm = type === "moeda" ? nv : nv === "" ? null : nv;
    if ((norm ?? null) === (value ?? null)) return;
    try {
      const salvo = await onSave(norm);
      if (salvo === false) setV(value ?? vazio());
    } catch {
      setV(value ?? vazio());
    }
  };

  return (
    <div className={cn("space-y-1", className)}>
      <Label className="text-xs">{label}</Label>
      {type === "moeda" ? (
        <div onBlur={() => void commit()}>
          <CurrencyInput value={v} onChange={setV} disabled={disabled} invalid={invalid} placeholder="Não informado" onClear={()=>setV(null)} />
        </div>
      ) : multiline ? (
        <Textarea
          value={v}
          onChange={(e) => setV(e.target.value)}
          onBlur={() => void commit()}
          disabled={disabled}
          className={cn(invalid && "border-destructive")}
        />
      ) : (
        <Input
          type={type === "date" ? "date" : type === "number" ? "number" : "text"}
          value={v}
          onChange={(e) => setV(e.target.value)}
          onBlur={() => void commit()}
          disabled={disabled}
          className={cn(invalid && "border-destructive")}
        />
      )}
      {hint && (
        <p className={cn("text-[11px]", invalid ? "text-destructive" : "text-muted-foreground")}>
          {hint}
        </p>
      )}
    </div>
  );
}

export function Pendencias({ itens }: { itens: string[] }) {
  if (!itens.length)
    return (
      <p className="text-xs text-success font-medium">
        Sem pendências — etapa pronta para conclusão.
      </p>
    );
  return (
    <ul className="text-xs text-destructive space-y-0.5 list-disc pl-4">
      {itens.slice(0, 12).map((x, i) => (
        <li key={i}>{x}</li>
      ))}
      {itens.length > 12 && <li>… e mais {itens.length - 12}</li>}
    </ul>
  );
}
