@extends('layouts.dashboard')

@section('title', 'Masuk - Dashboard Tandon')

@section('content')
<main class="login-shell flex min-h-screen items-center justify-center px-4 py-10">
    <button type="button" class="theme-toggle absolute right-4 top-4 sm:right-6 sm:top-6" data-theme-toggle>
        <svg class="theme-icon-light" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <circle cx="12" cy="12" r="4"/>
            <path d="M12 2v2m0 16v2M4.93 4.93l1.42 1.42m11.3 11.3 1.42 1.42M2 12h2m16 0h2M4.93 19.07l1.42-1.42m11.3-11.3 1.42-1.42"/>
        </svg>
        <svg class="theme-icon-dark" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <path d="M20.2 15.4A8.5 8.5 0 0 1 8.6 3.8 8.5 8.5 0 1 0 20.2 15.4Z"/>
        </svg>
        <span data-theme-label></span>
    </button>
    <section class="login-card w-full max-w-md rounded-3xl border border-slate-800 bg-slate-900 p-8 shadow-2xl sm:p-10">
        <div class="mb-7 flex items-center gap-3">
            <span class="brand-mark" aria-hidden="true">
                <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
                    <path d="M12 3.5c2.8 3.4 6.5 7.3 6.5 11.1a6.5 6.5 0 1 1-13 0C5.5 10.8 9.2 6.9 12 3.5Z"/>
                    <path d="M9 15.5a3 3 0 0 0 3 3"/>
                </svg>
            </span>
            <p class="text-sm font-semibold uppercase tracking-[0.16em] text-cyan-400">Monitoring Tandon</p>
        </div>
        <h1 class="text-3xl font-bold tracking-tight">Masuk dashboard</h1>
        <p class="mt-2 text-sm text-slate-400">Gunakan username atau email akun Anda.</p>

        @if ($errors->any())
            <div class="mt-6 rounded-xl border border-rose-900 bg-rose-950/60 p-3 text-sm text-rose-200" role="alert">
                {{ $errors->first() }}
            </div>
        @endif

        <form method="POST" action="{{ route('login.store') }}" class="mt-6 space-y-5">
            @csrf
            <label class="block text-sm font-medium">
                Username atau email
                <input name="login" value="{{ old('login') }}" required autocomplete="username"
                    class="mt-2 w-full rounded-xl border border-slate-700 bg-slate-950 px-4 py-3 text-white outline-none focus:border-cyan-400">
            </label>
            <label class="block text-sm font-medium">
                Password
                <input name="password" type="password" required autocomplete="current-password"
                    class="mt-2 w-full rounded-xl border border-slate-700 bg-slate-950 px-4 py-3 text-white outline-none focus:border-cyan-400">
            </label>
            <button class="w-full rounded-xl bg-cyan-500 px-4 py-3 font-semibold text-slate-950 hover:bg-cyan-400">
                Masuk
            </button>
        </form>
    </section>
</main>
@endsection
