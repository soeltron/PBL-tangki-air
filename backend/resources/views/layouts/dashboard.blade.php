<!doctype html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">
    <title>@yield('title', 'Dashboard Tandon')</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <script>
        (() => {
            const savedTheme = window.localStorage.getItem('tandon-theme');
            const preferredTheme = window.matchMedia('(prefers-color-scheme: light)').matches ? 'light' : 'dark';
            document.documentElement.dataset.theme = ['light', 'dark'].includes(savedTheme) ? savedTheme : preferredTheme;
        })();
    </script>
    <style>
        html[data-theme="dark"] {
            color-scheme: dark;
            --page: #0b1220;
            --surface: #111c2e;
            --surface-muted: #17243a;
            --text: #e7eef8;
            --muted: #9aabc1;
            --border: #293950;
            --accent: #22d3ee;
            --shadow: 0 18px 44px rgb(2 8 23 / 18%);
        }

        html[data-theme="light"] {
            color-scheme: light;
            --page: #f3f7fb;
            --surface: #ffffff;
            --surface-muted: #f1f6fa;
            --text: #17283e;
            --muted: #62758d;
            --border: #dce6ef;
            --accent: #087f8c;
            --shadow: 0 18px 44px rgb(41 72 105 / 9%);
        }

        body {
            min-height: 100vh;
            color: var(--text);
            background-color: var(--page) !important;
            background-image: radial-gradient(ellipse at 12% 0%, rgb(34 211 238 / 8%), transparent 36%),
                linear-gradient(145deg, #0b1220, #0d1728 54%, #101b2c);
            transition: color 180ms ease, background-color 180ms ease;
        }

        html[data-theme="light"] body {
            color: var(--text) !important;
            background-color: var(--page) !important;
            background-image: radial-gradient(ellipse at 12% 0%, rgb(8 127 140 / 8%), transparent 36%),
                linear-gradient(145deg, #f3f7fb, #f8fafc 54%, #edf4f8);
        }

        header {
            position: sticky;
            top: 0;
            z-index: 20;
            border-color: var(--border) !important;
            background-color: rgb(17 28 46 / 86%) !important;
            backdrop-filter: blur(16px);
        }

        html[data-theme="light"] header {
            background-color: rgb(255 255 255 / 88%) !important;
        }

        main {
            padding-bottom: 3rem;
        }

        main nav {
            scrollbar-width: thin;
        }

        main nav > button,
        main nav > a {
            border-color: var(--border) !important;
            background: var(--surface);
            color: var(--muted);
            transition: color 160ms ease, background-color 160ms ease, border-color 160ms ease, transform 160ms ease;
        }

        main nav > button:hover,
        main nav > a:hover {
            color: var(--text);
            transform: translateY(-1px);
        }

        main nav > .nav-button.border-cyan-500 {
            border-color: var(--accent) !important;
            background-color: var(--surface-muted) !important;
            color: var(--text);
            box-shadow: inset 0 -2px 0 var(--accent);
        }

        main [class*="rounded-2xl"][class*="border"],
        .login-card {
            box-shadow: var(--shadow);
        }

        input:not([type="checkbox"]),
        select {
            color: var(--text);
            background-color: var(--surface) !important;
            border-color: var(--border) !important;
        }

        input::placeholder {
            color: var(--muted);
        }

        input:focus,
        select:focus,
        button:focus-visible,
        a:focus-visible {
            outline: 2px solid var(--accent);
            outline-offset: 2px;
        }

        button,
        a {
            transition-property: color, background-color, border-color, box-shadow, transform;
            transition-duration: 160ms;
        }

        table thead {
            background-color: var(--surface-muted) !important;
        }

        table th {
            color: var(--muted) !important;
            font-size: 0.72rem;
            font-weight: 700;
            letter-spacing: 0.04em;
            text-transform: uppercase;
        }

        table td {
            border-color: var(--border) !important;
        }

        .theme-toggle {
            display: inline-flex;
            min-height: 2.5rem;
            align-items: center;
            justify-content: center;
            gap: 0.5rem;
            border: 1px solid var(--border);
            border-radius: 0.8rem;
            background: var(--surface);
            padding: 0.55rem 0.8rem;
            color: var(--text);
            font-size: 0.82rem;
            font-weight: 600;
        }

        .theme-toggle:hover {
            border-color: var(--accent);
            transform: translateY(-1px);
        }

        .theme-toggle svg {
            height: 1rem;
            width: 1rem;
        }

        html[data-theme="dark"] .theme-icon-dark,
        html[data-theme="light"] .theme-icon-light {
            display: none;
        }

        .brand-mark {
            display: grid;
            height: 2.75rem;
            width: 2.75rem;
            flex: none;
            place-items: center;
            border: 1px solid rgb(34 211 238 / 24%);
            border-radius: 0.95rem;
            background: linear-gradient(145deg, rgb(34 211 238 / 18%), rgb(34 211 238 / 5%));
            color: var(--accent);
        }

        .brand-mark svg {
            height: 1.4rem;
            width: 1.4rem;
        }

        .login-shell {
            position: relative;
            isolation: isolate;
            background-image: radial-gradient(ellipse at 50% 40%, rgb(34 211 238 / 9%), transparent 52%);
        }

        .login-card {
            border-color: var(--border) !important;
            background-color: var(--surface) !important;
        }

        html[data-theme="light"] [class*="bg-slate-"]:not(body) {
            background-color: var(--surface-muted) !important;
        }

        html[data-theme="light"] [class*="bg-slate-900"] {
            background-color: var(--surface) !important;
        }

        html[data-theme="light"] [class*="text-slate-100"],
        html[data-theme="light"] [class*="text-slate-200"],
        html[data-theme="light"] [class*="text-slate-300"] {
            color: var(--text) !important;
        }

        html[data-theme="light"] [class*="text-slate-400"],
        html[data-theme="light"] [class*="text-slate-500"],
        html[data-theme="light"] [class*="text-slate-600"] {
            color: var(--muted) !important;
        }

        html[data-theme="light"] [class*="border-slate-"] {
            border-color: var(--border) !important;
        }

        html[data-theme="light"] [class*="text-cyan-"] {
            color: var(--accent) !important;
        }

        html[data-theme="light"] [class*="bg-rose-950"] {
            background-color: #fff1f2 !important;
        }

        html[data-theme="light"] [class*="text-rose-200"] {
            color: #be123c !important;
        }

        html[data-theme="light"] [class*="bg-emerald-950"] {
            background-color: #ecfdf5 !important;
        }

        html[data-theme="light"] [class*="text-emerald-200"] {
            color: #047857 !important;
        }

        @media (max-width: 640px) {
            .theme-toggle {
                padding-inline: 0.65rem;
            }
        }

        @media (prefers-reduced-motion: reduce) {
            *,
            *::before,
            *::after {
                scroll-behavior: auto !important;
                transition-duration: 0.01ms !important;
            }
        }
    </style>
</head>
<body class="min-h-screen bg-slate-950 text-slate-100 antialiased">
    @yield('content')
    @stack('scripts')
    <script>
        (() => {
            const toggleButtons = document.querySelectorAll('[data-theme-toggle]');
            const updateThemeButtons = () => {
                const isLight = document.documentElement.dataset.theme === 'light';
                toggleButtons.forEach((button) => {
                    button.setAttribute('aria-label', `Aktifkan tema ${isLight ? 'gelap' : 'terang'}`);
                    button.setAttribute('aria-pressed', String(isLight));
                    button.querySelector('[data-theme-label]').textContent = isLight ? 'Gelap' : 'Terang';
                });
            };

            toggleButtons.forEach((button) => {
                button.addEventListener('click', () => {
                    const nextTheme = document.documentElement.dataset.theme === 'light' ? 'dark' : 'light';
                    document.documentElement.dataset.theme = nextTheme;
                    window.localStorage.setItem('tandon-theme', nextTheme);
                    updateThemeButtons();
                    document.dispatchEvent(new CustomEvent('themechange'));
                });
            });

            updateThemeButtons();
        })();
    </script>
</body>
</html>
