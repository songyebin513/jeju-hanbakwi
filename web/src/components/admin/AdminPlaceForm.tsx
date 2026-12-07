"use client";

// 가게 추가 · 고치기 입력 판. 저장은 부모가 넘겨 준 onSave 가 하고, 여기서는 입력 · 검사 · 오류 문구만 맡습니다.
import { useState } from "react";
import { AlertCircle, Loader2 } from "lucide-react";
import { formFromPlace, EMPTY_FORM, payloadFromForm, validateForm, type PlaceForm, type PlacePayload } from "@/lib/admin";
import { errorMessage } from "@/lib/api";
import { ADMIN_TEXT } from "@/lib/brand";
import { PLACE_AREAS, PLACE_CATEGORIES, type Place, type PlaceCategory } from "@/lib/places";

const INPUT = "w-full rounded-card border border-line bg-surface px-3 py-2 text-sm focus-visible:outline-2 focus-visible:outline-secondary";
const BUTTON = "rounded-pill bg-ink px-5 py-2 text-sm font-semibold text-sand hover:bg-ink/85 disabled:opacity-60";

type Props = {
  place: Place | null; // 고칠 가게. null 이면 새로 추가
  onSave: (payload: PlacePayload, id?: string) => Promise<void>;
  onCancel: () => void;
};

export function AdminPlaceForm({ place, onSave, onCancel }: Props) {
  const [form, setForm] = useState<PlaceForm>(() => (place ? formFromPlace(place) : EMPTY_FORM));
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const F = ADMIN_TEXT.fields;
  const set = (key: keyof PlaceForm) => (value: string) => setForm((prev) => ({ ...prev, [key]: value }));

  const submit = async (event: React.FormEvent) => {
    event.preventDefault();
    const problem = validateForm(form);
    if (problem) {
      setError(problem);
      return;
    }
    setSaving(true);
    setError("");
    try {
      await onSave(payloadFromForm(form, place ?? undefined), place?.id);
      onCancel(); // 저장되면 판을 닫습니다
    } catch (e) {
      setError(errorMessage(e));
      setSaving(false);
    }
  };

  const text = (key: keyof PlaceForm, label: string, type = "text") => (
    <label className="block space-y-1 text-sm">
      <span className="font-medium text-muted">{label}</span>
      <input type={type} value={form[key]} onChange={(e) => set(key)(e.target.value)} className={INPUT} />
    </label>
  );
  const area = (key: keyof PlaceForm, label: string, rows = 2) => (
    <label className="block space-y-1 text-sm">
      <span className="font-medium text-muted">{label}</span>
      <textarea value={form[key]} rows={rows} onChange={(e) => set(key)(e.target.value)} className={INPUT} />
    </label>
  );

  return (
    <form onSubmit={submit} className="space-y-4 rounded-card border border-line bg-tile/40 p-4 md:p-5" aria-label={place ? ADMIN_TEXT.formEdit : ADMIN_TEXT.formAdd}>
      <h2 className="font-display text-2xl font-medium">{place ? ADMIN_TEXT.formEdit : ADMIN_TEXT.formAdd}</h2>
      <div className="grid gap-3 md:grid-cols-2">
        {text("name", F.name)}
        <label className="block space-y-1 text-sm">
          <span className="font-medium text-muted">{F.category}</span>
          <select value={form.category} onChange={(e) => set("category")(e.target.value as PlaceCategory)} className={INPUT}>
            {PLACE_CATEGORIES.filter((c) => c !== "전체").map((c) => (
              <option key={c}>{c}</option>
            ))}
          </select>
        </label>
        <label className="block space-y-1 text-sm">
          <span className="font-medium text-muted">{F.area}</span>
          <select value={form.area} onChange={(e) => set("area")(e.target.value)} className={INPUT}>
            {PLACE_AREAS.filter((a) => a !== "전체 지역").map((a) => (
              <option key={a}>{a}</option>
            ))}
          </select>
        </label>
        {text("address", F.address)}
        {text("kakao_url", F.kakao_url)}
        <div className="grid grid-cols-2 gap-3">
          {text("lat", F.lat)}
          {text("lng", F.lng)}
        </div>
      </div>
      {text("one_liner", F.one_liner)}
      <div className="grid gap-3 md:grid-cols-2">
        {area("atmosphere", F.atmosphere, 3)}
        {area("tip", F.tip, 3)}
        {text("stay", F.stay)}
        {text("note", F.note)}
      </div>

      {error && (
        <p role="alert" className="flex items-start gap-2 text-sm text-primary">
          <AlertCircle size={16} className="mt-0.5 shrink-0" aria-hidden />
          <span>
            <b>{ADMIN_TEXT.saveFailed}</b> · {error}
          </span>
        </p>
      )}
      <div className="flex gap-2">
        <button type="submit" disabled={saving} className={BUTTON}>
          {saving ? (
            <span className="inline-flex items-center gap-1.5">
              <Loader2 size={14} className="animate-spin" aria-hidden />
              {ADMIN_TEXT.saving}
            </span>
          ) : (
            ADMIN_TEXT.save
          )}
        </button>
        <button type="button" onClick={onCancel} disabled={saving} className="rounded-pill border border-line px-5 py-2 text-sm font-semibold hover:bg-tile disabled:opacity-60">
          {ADMIN_TEXT.cancel}
        </button>
      </div>
    </form>
  );
}
