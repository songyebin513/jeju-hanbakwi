"use client";

// 가게 사진 올리기 판: [지금 사진 · 빼기] → [파일 고르기 · 미리 보기] → [설명 · 찍은 사람 · 출처 · 허락 확인] → [올리기]
// 저장은 부모가 넘겨 준 onUpload · onRemove 가 하고, 여기서는 입력 · 검사 · 파일 읽기 · 오류 문구만 맡습니다.
import { useEffect, useState } from "react";
import { AlertCircle, Loader2, Trash2 } from "lucide-react";
import {
  EMPTY_PHOTO_FORM, isUploadedPhoto, PHOTO_TYPES, photoPayload, stripDataUrl, validatePhoto,
  type PhotoForm, type PhotoPayload, type PhotoType,
} from "@/lib/adminPhoto";
import { errorMessage } from "@/lib/api";
import { ADMIN_TEXT } from "@/lib/brand";
import type { Place } from "@/lib/places";

const INPUT = "w-full rounded-card border border-line bg-surface px-3 py-2 text-sm focus-visible:outline-2 focus-visible:outline-secondary";
const BUTTON = "rounded-pill bg-ink px-5 py-2 text-sm font-semibold text-sand hover:bg-ink/85 disabled:opacity-60";
const SMALL = "inline-flex items-center gap-1 rounded-pill border border-line px-3 py-1 text-xs font-semibold hover:bg-tile disabled:opacity-60";

type Props = {
  place: Place;
  onUpload: (payload: PhotoPayload) => Promise<void>;
  onRemove: () => Promise<void>;
  onClose: () => void;
};

/** 파일을 base64 로 읽습니다(FileReader 는 브라우저에만 있어 계산 파일이 아닌 여기에 둡니다). */
function readBase64(file: File): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(stripDataUrl(String(reader.result)));
    reader.onerror = () => reject(reader.error);
    reader.readAsDataURL(file);
  });
}

export function AdminPhotoForm({ place, onUpload, onRemove, onClose }: Props) {
  const T = ADMIN_TEXT.photo;
  const [file, setFile] = useState<File | null>(null);
  const [preview, setPreview] = useState("");
  const [form, setForm] = useState<PhotoForm>({ ...EMPTY_PHOTO_FORM, credit: place.name });
  const [busy, setBusy] = useState<"upload" | "remove" | null>(null);
  const [error, setError] = useState("");
  const current = place.photo;

  // 미리 보기 주소는 다 쓰면 풀어 줍니다(메모리)
  useEffect(() => {
    if (!file) return;
    const url = URL.createObjectURL(file);
    // eslint-disable-next-line react-hooks/set-state-in-effect
    setPreview(url);
    return () => URL.revokeObjectURL(url);
  }, [file]);

  const upload = async (event: React.FormEvent) => {
    event.preventDefault();
    const problem = validatePhoto(file, form);
    if (problem || !file) {
      setError(problem ?? "");
      return;
    }
    setBusy("upload");
    setError("");
    let base64: string;
    try {
      base64 = await readBase64(file);
    } catch {
      setError(T.readFailed);
      setBusy(null);
      return;
    }
    try {
      await onUpload(photoPayload(base64, file.type as PhotoType, form));
      onClose(); // 올리면 판을 닫습니다
    } catch (e) {
      setError(errorMessage(e));
      setBusy(null);
    }
  };

  const remove = async () => {
    if (!window.confirm(T.removeConfirm)) return;
    setBusy("remove");
    setError("");
    try {
      await onRemove();
      onClose();
    } catch (e) {
      setError(errorMessage(e));
      setBusy(null);
    }
  };

  return (
    <form onSubmit={upload} className="space-y-4 rounded-card border border-line bg-tile/40 p-4 md:p-5" aria-label={T.title(place.name)}>
      <h2 className="font-display text-2xl font-medium">{T.title(place.name)}</h2>
      <p className="break-keep text-sm text-muted">{T.rule}</p>

      <div className="space-y-2">
        <p className="text-sm font-medium text-muted">{T.current}</p>
        {current ? (
          <div className="flex flex-wrap items-end gap-3">
            {/* 관리자 화면 미리 보기라 최적화(next/image) 없이 그대로 보여 줍니다 */}
            <img src={current.src} alt={current.alt} className="h-28 w-40 rounded-card object-cover" />
            <div className="space-y-1 text-xs text-muted">
              <p>
                {current.credit} · {current.license}
              </p>
              {!isUploadedPhoto(current.src) && <p className="max-w-xs break-keep">{T.webPhoto}</p>}
              <button type="button" onClick={() => void remove()} disabled={busy !== null} className={SMALL}>
                <Trash2 size={12} aria-hidden />
                {busy === "remove" ? T.removing : T.remove}
              </button>
            </div>
          </div>
        ) : (
          <p className="text-sm text-muted">{T.none}</p>
        )}
      </div>

      <div className="grid gap-3 md:grid-cols-2">
        <label className="block space-y-1 text-sm">
          <span className="font-medium text-muted">{T.file}</span>
          <input
            type="file"
            accept={PHOTO_TYPES.join(",")}
            onChange={(e) => setFile(e.target.files?.[0] ?? null)}
            className={INPUT}
          />
        </label>
        {file && preview && (
          <img src={preview} alt="" className="h-28 w-40 rounded-card object-cover" />
        )}
        <label className="block space-y-1 text-sm">
          <span className="font-medium text-muted">{T.alt}</span>
          <input value={form.alt} maxLength={100} onChange={(e) => setForm({ ...form, alt: e.target.value })} className={INPUT} />
        </label>
        <label className="block space-y-1 text-sm">
          <span className="font-medium text-muted">{T.credit}</span>
          <input value={form.credit} maxLength={50} onChange={(e) => setForm({ ...form, credit: e.target.value })} className={INPUT} />
        </label>
      </div>

      <fieldset className="space-y-1 text-sm">
        <legend className="font-medium text-muted">{T.source}</legend>
        <div className="flex flex-wrap gap-4">
          {(["owner", "self"] as const).map((value) => (
            <label key={value} className="inline-flex items-center gap-1.5">
              <input type="radio" name="photo-source" checked={form.source === value} onChange={() => setForm({ ...form, source: value })} />
              {T[value]}
            </label>
          ))}
        </div>
      </fieldset>

      <label className="flex items-start gap-2 text-sm">
        <input type="checkbox" checked={form.permission} onChange={(e) => setForm({ ...form, permission: e.target.checked })} className="mt-1" />
        <span className="break-keep">{T.permission}</span>
      </label>

      {error && (
        <p role="alert" className="flex items-start gap-2 text-sm text-primary">
          <AlertCircle size={16} className="mt-0.5 shrink-0" aria-hidden />
          <span>
            <b>{T.failed}</b> · {error}
          </span>
        </p>
      )}
      <div className="flex gap-2">
        <button type="submit" disabled={busy !== null} className={BUTTON}>
          {busy === "upload" ? (
            <span className="inline-flex items-center gap-1.5">
              <Loader2 size={14} className="animate-spin" aria-hidden />
              {T.uploading}
            </span>
          ) : (
            T.upload
          )}
        </button>
        <button type="button" onClick={onClose} disabled={busy !== null} className="rounded-pill border border-line px-5 py-2 text-sm font-semibold hover:bg-tile disabled:opacity-60">
          {T.close}
        </button>
      </div>
    </form>
  );
}
