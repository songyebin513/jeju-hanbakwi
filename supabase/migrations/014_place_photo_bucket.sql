-- 014_place_photo_bucket.sql — 관리자가 올리는 가게 사진을 둘 공개 버킷(Supabase Storage)
-- Supabase 대시보드 > SQL Editor 에서 실행합니다. (여러 번 실행해도 안전)
--
-- 왜 공개 버킷: 웹 · 앱이 사진 주소로 바로 읽어야 해서 읽기는 누구나 됩니다.
-- 올리기 · 지우기는 서버(PUT · DELETE /admin/places/{id}/photo)가 비밀 키로만 합니다.
-- 그래서 storage.objects 에 쓰기 정책(policy)을 만들지 않습니다(정책이 없으면 비밀 키 말고는 못 씀).
-- 파일 크기는 3MB, 형식은 JPG · PNG · WEBP 만.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('place-photos', 'place-photos', true, 3145728, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;
