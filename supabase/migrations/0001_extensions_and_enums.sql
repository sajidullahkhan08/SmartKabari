create extension if not exists pgcrypto;
create type public.user_role as enum ('customer','collector');
create type public.account_status as enum ('pending','active','suspended');
create type public.booking_status as enum ('requested','accepted','in_progress','weighed','completed','cancelled');
