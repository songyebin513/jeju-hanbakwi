"use client";

// 관리자 가게 관리 화면: [제목] → [검색 · 종류 · 추가] → [가게 표(고치기 · 사진 · 숨기기/보이기)] → [쪽 넘기기]
// 관리자인지는 서버가 정합니다(ADMIN_EMAILS). 로그인 전 · 관리자 아님 · 서버 오류 · 빈 목록 상태를 모두 보여 줍니다.
// 화면은 조립만 하고, 상태는 hooks/useAdminPlaces, 서버 호출은 lib/api.ts 가 맡습니다.
import { useState } from "react";
import { AlertCircle, Camera, Loader2, LogIn, LogOut, Pencil, Plus, Search, Eye, EyeOff } from "lucide-react";
import { AdminNav } from "@/components/admin/AdminNav";
import { AdminAiPanel } from "@/components/admin/AdminAiPanel";
import { AdminPhotoForm } from "@/components/admin/AdminPhotoForm";
import { AdminPlaceForm } from "@/components/admin/AdminPlaceForm";
import { PlaceChips } from "@/components/place/PlaceChips";
import { useAdminPlaces } from "@/hooks/useAdminPlaces";
import { useAuth } from "@/hooks/useAuth";
import { errorMessage } from "@/lib/api";
import { displayName } from "@/lib/auth";
import { ADMIN_TEXT, AUTH_TEXT } from "@/lib/brand";
import { PLACE_CATEGORIES, type Place } from "@/lib/places";

const BUTTON = "rounded-pill bg-ink px-5 py-2.5 text-sm font-semibold text-sand hover:bg-ink/85 disabled:opacity-60";
const SMALL = "inline-flex items-center gap-1 rounded-pill border border-line px-3 py-1 text-xs font-semibold hover:bg-tile disabled:opacity-60";

export default function AdminPage() {
  const auth = useAuth();
  const admin = useAdminPlaces(auth.status === "signedIn" ? auth.token : null);
  // editing: null 이면 입력 판 닫힘, "new" 면 추가, 가게면 그 가게 고치기
  const [editing, setEditing] = useState<Place | "new" | null>(null);
  const [photoFor, setPhotoFor] = useState<Place | null>(null); // 사진 판을 연 가게
  const [busyId, setBusyId] = useState<string | null>(null); // 숨기기 · 보이기를 처리 중인 가게
  const [hideError, setHideError] = useState("");

  const toggleHidden = async (place: Place) => {
    setBusyId(place.id);
    setHideError("");
    try {
      await admin.setHidden(place.id, !place.hidden);
    } catch (e) {
      setHideError(errorMessage(e));
    } finally {
      setBusyId(null);
    }
  };

  const head = (
    <section className="space-y-3 border-b border-line pb-5 pt-2">
      <AdminNav current="places" />
      <h1 className="break-keep font-display text-4xl font-medium tracking-[-0.02em] md:text-6xl">{ADMIN_TEXT.title}</h1>
      <p className="max-w-2xl break-keep text-muted">{ADMIN_TEXT.description}</p>
      {/* 머리띠에는 로그인 버튼이 없어서, 관리자 화면에서 바로 로그아웃할 수 있게 합니다(다른 계정으로 바꿔 볼 때도 씁니다) */}
      {auth.status === "signedIn" && (
        <p className="flex flex-wrap items-center gap-2 text-sm text-muted">
          <span>{displayName(auth.me?.email)}</span>
          <button type="button" onClick={() => void auth.signOut()} className={SMALL}>
            <LogOut size={12} aria-hidden />
            {AUTH_TEXT.signOut}
          </button>
        </p>
      )}
    </section>
  );

  // 로그인 전 · 확인 중
  if (auth.status !== "signedIn") {
    return (
      <div className="space-y-6">
        {head}
        {auth.status === "signedOut" ? (
          <button type="button" onClick={() => void auth.signIn()} className={`${BUTTON} inline-flex items-center gap-1.5`}>
            <LogIn size={16} aria-hidden />
            {AUTH_TEXT.signIn}
          </button>
        ) : (
          <p role="status" className="text-muted">
            {auth.status === "checking" ? AUTH_TEXT.checking : auth.status === "disabled" ? AUTH_TEXT.notConfigured : AUTH_TEXT.serverCheckFailed}
          </p>
        )}
        {auth.status === "signedOut" && <p className="text-sm text-muted">{ADMIN_TEXT.login}</p>}
      </div>
    );
  }

  if (admin.status === "forbidden") {
    return (
      <div className="space-y-6">
        {head}
        <p role="alert" className="rounded-card border border-line bg-surface px-4 py-3">{ADMIN_TEXT.forbidden}</p>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {head}

      {auth.token && <AdminAiPanel token={auth.token} onApplied={() => void admin.retry()} />}

      <section className="flex flex-wrap items-end gap-3">
        <label className="relative block min-w-56 flex-1">
          <Search size={16} className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-muted" aria-hidden />
          <input
            type="search"
            value={admin.q}
            onChange={(e) => admin.setQ(e.target.value)}
            placeholder={ADMIN_TEXT.searchPlaceholder}
            aria-label={ADMIN_TEXT.searchPlaceholder}
            className="w-full rounded-pill border border-line bg-surface py-2.5 pl-9 pr-4 text-sm focus-visible:outline-2 focus-visible:outline-secondary"
          />
        </label>
        <button type="button" onClick={() => setEditing("new")} className={`${BUTTON} inline-flex items-center gap-1.5`}>
          <Plus size={16} aria-hidden />
          {ADMIN_TEXT.add}
        </button>
      </section>

      <PlaceChips label="종류" options={PLACE_CATEGORIES} value={admin.category} onChange={admin.setCategory} />

      {editing && (
        // key: 다른 가게를 고르면 입력칸을 새로 채웁니다
        <AdminPlaceForm
          key={editing === "new" ? "new" : editing.id}
          place={editing === "new" ? null : editing}
          onSave={admin.save}
          onCancel={() => setEditing(null)}
        />
      )}

      {photoFor && (
        // key: 다른 가게를 고르면 입력칸을 새로 채웁니다
        <AdminPhotoForm
          key={photoFor.id}
          place={photoFor}
          onUpload={(payload) => admin.uploadPhoto(photoFor.id, payload)}
          onRemove={() => admin.removePhoto(photoFor.id)}
          onClose={() => setPhotoFor(null)}
        />
      )}

      {admin.status === "loading" && admin.items.length === 0 && (
        <p role="status" className="flex items-center gap-2 text-muted">
          <Loader2 size={16} className="animate-spin" aria-hidden />
          {ADMIN_TEXT.loading}
        </p>
      )}

      {admin.status === "error" && (
        <div role="alert" className="space-y-2 rounded-card border border-line bg-surface p-4">
          <p className="flex items-center gap-2 font-semibold">
            <AlertCircle size={16} aria-hidden />
            {ADMIN_TEXT.errorTitle}
          </p>
          <p className="text-sm text-muted">{admin.error}</p>
          <button type="button" onClick={() => void admin.retry()} className={BUTTON}>
            {ADMIN_TEXT.retry}
          </button>
        </div>
      )}

      {admin.status === "ready" && (
        <section className="space-y-3">
          <p className="text-sm text-muted">{ADMIN_TEXT.count(admin.total)}</p>
          {hideError && (
            <p role="alert" className="text-sm text-primary">
              <b>{ADMIN_TEXT.hideFailed}</b> · {hideError}
            </p>
          )}
          {admin.items.length === 0 ? (
            <p className="rounded-card border border-line bg-surface px-4 py-6 text-center text-muted">{ADMIN_TEXT.empty}</p>
          ) : (
            <ul className="divide-y divide-line rounded-card border border-line bg-surface">
              {admin.items.map((place) => (
                <li key={place.id} className={`flex flex-wrap items-center gap-3 px-4 py-3 ${place.hidden ? "bg-tile/50" : ""}`}>
                  <div className={`min-w-0 flex-1 ${place.hidden ? "opacity-60" : ""}`}>
                    <p className="break-keep font-semibold">
                      {place.name}
                      {place.hidden && <span className="ml-2 rounded-pill bg-ink px-2 py-0.5 align-middle text-xs font-semibold text-sand">{ADMIN_TEXT.hiddenBadge}</span>}
                      {place.photo && <span className="ml-2 rounded-pill border border-line px-2 py-0.5 align-middle text-xs font-semibold text-muted">{ADMIN_TEXT.photo.badge}</span>}
                    </p>
                    <p className="break-keep text-xs text-muted">
                      {place.category} · {place.area}
                      {place.address && ` · ${place.address}`}
                    </p>
                  </div>
                  <button type="button" onClick={() => setEditing(place)} className={SMALL} aria-label={`${place.name} ${ADMIN_TEXT.edit}`}>
                    <Pencil size={12} aria-hidden />
                    {ADMIN_TEXT.edit}
                  </button>
                  <button type="button" onClick={() => setPhotoFor(place)} className={SMALL} aria-label={`${place.name} ${ADMIN_TEXT.photo.button}`}>
                    <Camera size={12} aria-hidden />
                    {ADMIN_TEXT.photo.button}
                  </button>
                  <button
                    type="button"
                    onClick={() => void toggleHidden(place)}
                    disabled={busyId === place.id}
                    className={SMALL}
                    aria-label={`${place.name} ${place.hidden ? ADMIN_TEXT.unhide : ADMIN_TEXT.hide}`}
                  >
                    {place.hidden ? <Eye size={12} aria-hidden /> : <EyeOff size={12} aria-hidden />}
                    {busyId === place.id ? ADMIN_TEXT.hiding : place.hidden ? ADMIN_TEXT.unhide : ADMIN_TEXT.hide}
                  </button>
                </li>
              ))}
            </ul>
          )}

          {admin.pages > 1 && (
            <nav className="flex items-center justify-center gap-3" aria-label="쪽">
              <button type="button" className={SMALL} disabled={admin.page <= 1} onClick={() => admin.setPage(admin.page - 1)}>
                {ADMIN_TEXT.prev}
              </button>
              <span className="text-sm text-muted">{ADMIN_TEXT.pageOf(admin.page, admin.pages)}</span>
              <button type="button" className={SMALL} disabled={admin.page >= admin.pages} onClick={() => admin.setPage(admin.page + 1)}>
                {ADMIN_TEXT.next}
              </button>
            </nav>
          )}
        </section>
      )}

    </div>
  );
}
