-- 하늘의 연대기: 7차 설정 (실시간 서버 점검 / 최소 버전 관리)
-- 먼저 setup.sql ~ setup3_admin.sql을 실행한 뒤에 이 파일을 실행하세요. 여러 번 실행해도 안전해요.
-- 기존 함수와 표는 건드리지 않고, 새 표와 관리자 전용 함수만 추가해요.

-- 1. 서버 점검·버전 상태 표 (항상 id = 1 한 줄만 사용)
create table if not exists public.app_status (
  id int primary key check (id = 1),
  maintenance boolean not null default false,
  message text not null default '',
  until text not null default '',
  latest_version text not null default '',
  updated_at timestamptz not null default now(),
  updated_by uuid default auth.uid()
);

-- 기본 한 줄 생성 (이미 있으면 건드리지 않음)
insert into public.app_status (id, maintenance, message, until, latest_version)
values (1, false, '', '', '')
on conflict (id) do nothing;

-- 2. 보안 규칙(RLS): 누구나 읽기 가능(로그인 전 화면에서도 점검 안내 표시), 수정은 관리자 RPC로만 가능
alter table public.app_status enable row level security;
drop policy if exists "app_status read" on public.app_status;
create policy "app_status read" on public.app_status for select to anon, authenticated using (true);
grant select on public.app_status to anon, authenticated;

-- 실시간 반영(Realtime) 활성화: 관리자가 버튼 누르면 접속 중인 모든 유저에게 즉시 전달
do $$ begin
  alter publication supabase_realtime add table public.app_status;
exception when others then null;
end $$;

-- 3. 관리자 전용 점검 ON/OFF · 버전 변경 함수
create or replace function public.admin_set_maintenance(
  p_on boolean,
  p_msg text default '',
  p_until text default '',
  p_ver text default ''
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_msg text := left(coalesce(trim(p_msg), ''), 140);
  v_until text := left(coalesce(trim(p_until), ''), 40);
  v_ver text := left(coalesce(trim(p_ver), ''), 40);
  v_row public.app_status;
begin
  if not public.is_admin() then
    raise exception 'forbidden';
  end if;

  insert into public.app_status (id, maintenance, message, until, latest_version, updated_at, updated_by)
  values (1, coalesce(p_on, false), v_msg, v_until, v_ver, now(), auth.uid())
  on conflict (id) do update set
    maintenance = excluded.maintenance,
    message = excluded.message,
    until = excluded.until,
    latest_version = excluded.latest_version,
    updated_at = now(),
    updated_by = auth.uid()
  returning * into v_row;

  -- 관리자 기록 남기기 (admin_log 테이블이 있으면 기록)
  begin
    insert into public.admin_log (admin_id, action, detail)
    values (
      auth.uid(),
      case when v_row.maintenance then 'maintenance_on' else 'maintenance_off' end,
      jsonb_build_object('message', v_row.message, 'until', v_row.until, 'latest_version', v_row.latest_version)
    );
  exception when undefined_table then null;
  end;

  return jsonb_build_object(
    'maintenance', v_row.maintenance,
    'message', v_row.message,
    'until', v_row.until,
    'latest_version', v_row.latest_version,
    'updated_at', v_row.updated_at
  );
end;
$$;

revoke all on function public.admin_set_maintenance(boolean, text, text, text) from public;
grant execute on function public.admin_set_maintenance(boolean, text, text, text) to authenticated;
