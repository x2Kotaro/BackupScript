import React from 'react';
import type { Theme } from '../types';

/**
 * Back-office design tokens. Colours swap on `theme`; state is told by fill
 * weight and border style rather than hue (success = filled chip, danger =
 * hard outline, pending = dashed outline).
 */
export function ThemeStyle({ theme }: { theme: Theme }) {
    return (
        <style>{`
            :root {
                --bg-background: ${theme === 'dark' ? '#070a12' : '#ffffff'};
                --bg-surface: ${theme === 'dark' ? '#0b0e16' : '#ffffff'};
                --bg-surface-hover: ${theme === 'dark' ? 'rgba(35, 175, 220, 0.06)' : 'rgba(35, 175, 220, 0.06)'};
                --bg-active: ${theme === 'dark' ? 'rgba(35, 175, 220, 0.12)' : 'rgba(35, 175, 220, 0.10)'};
                --border-color: ${theme === 'dark' ? '#141a2a' : '#e5e7eb'};
                --text-primary: ${theme === 'dark' ? '#ffffff' : '#111827'};
                --text-secondary: ${theme === 'dark' ? '#a1a1aa' : '#71717a'};
                --text-muted: ${theme === 'dark' ? '#71717a' : '#a1a1aa'};

                /* ── Brand tone scale ──
                   The storefront blues (#415faa / #23afdc / #6ec8d2) carry
                   the accent; state is still told by fill weight and
                   border style: success = filled chip, danger = hard
                   outline, pending = dashed outline. */
                --bo-accent: ${theme === 'dark' ? '#23afdc' : '#1f9fcb'};
                --bo-accent-hover: ${theme === 'dark' ? '#6ec8d2' : '#415faa'};
                --bo-accent-contrast: #ffffff;
                --bo-tone-faint-bg: ${theme === 'dark' ? 'rgba(255, 255, 255, 0.03)' : 'rgba(0, 0, 0, 0.02)'};
                --bo-tone-soft-bg: ${theme === 'dark' ? 'rgba(255, 255, 255, 0.06)' : 'rgba(0, 0, 0, 0.04)'};
                --bo-tone-strong-bg: ${theme === 'dark' ? 'rgba(255, 255, 255, 0.10)' : 'rgba(0, 0, 0, 0.07)'};
                --bo-tone-stronger-bg: ${theme === 'dark' ? 'rgba(255, 255, 255, 0.16)' : 'rgba(0, 0, 0, 0.12)'};
                --bo-tone-soft-border: ${theme === 'dark' ? 'rgba(255, 255, 255, 0.14)' : 'rgba(0, 0, 0, 0.12)'};
                --bo-tone-strong-border: ${theme === 'dark' ? 'rgba(255, 255, 255, 0.30)' : 'rgba(0, 0, 0, 0.26)'};
                --bo-focus-border: ${theme === 'dark' ? 'rgba(35, 175, 220, 0.7)' : 'rgba(31, 159, 203, 0.7)'};
                --bo-chart-line: ${theme === 'dark' ? '#23afdc' : '#1f9fcb'};
                --bo-chart-line-alt: ${theme === 'dark' ? '#415faa' : '#6ec8d2'};
            }
            ::-webkit-scrollbar {
                width: 8px;
                height: 8px;
            }
            /* Enforce cursor: text on text elements */
            h1, h2, h3, h4, h5, h6, p, span, td, div {
                cursor: inherit;
            }
            .text-content, p, span.text-sm, h1, h2, h3, div.text-xs, div.text-sm, div.text-base, div.text-xl, div.text-2xl, div.text-3xl, div.text-4xl {
                cursor: text;
            }
            /* Exclude sidebar from text cursor */
            aside, aside * {
                cursor: pointer !important;
            }
            /* Re-enable pointer for buttons in sidebar */
            aside button, aside a, aside [role="button"], aside .cursor-pointer {
                cursor: pointer !important;
            }
            button, a, [role="button"], .cursor-pointer, select {
                cursor: pointer !important;
            }
            ::-webkit-scrollbar-track {
                background: var(--bg-background);
            }
            ::-webkit-scrollbar-thumb {
                background: var(--bo-tone-strong-bg);
                border-radius: 4px;
            }
            ::-webkit-scrollbar-thumb:hover {
                background: var(--bo-tone-stronger-bg);
            }
            .glow-text {
                text-shadow: none;
            }
            .glow-indicator {
                box-shadow: none;
            }
            .chart-gradient {
                background: linear-gradient(180deg, rgba(35, 175, 220, ${theme === 'dark' ? '0.12' : '0.10'}) 0%, transparent 100%);
            }
            /* One focus treatment for the whole back office */
            .backoffice input:focus-visible,
            .backoffice select:focus-visible,
            .backoffice textarea:focus-visible,
            .backoffice button:focus-visible,
            .backoffice a:focus-visible {
                outline: 2px solid var(--bo-focus-border);
                outline-offset: 2px;
            }
            .backoffice input:focus,
            .backoffice select:focus,
            .backoffice textarea:focus {
                border-color: var(--bo-focus-border);
            }
            .backoffice tbody tr {
                transition: background-color 150ms ease;
            }
            .backoffice tbody tr:hover {
                background-color: var(--bo-tone-faint-bg);
            }
            .chart-line {
                stroke: var(--bo-chart-line);
                stroke-width: 2;
                fill: none;
            }
            .chart-area {
                fill: url(#gradient);
            }
            .fade-enter {
                opacity: 0;
                transform: translateY(10px);
            }
            .fade-enter-active {
                opacity: 1;
                transform: translateY(0);
                transition: opacity 300ms, transform 300ms;
            }
            .fade-exit {
                opacity: 1;
                transform: translateY(0);
            }
            .fade-exit-active {
                opacity: 0;
                transform: translateY(-10px);
                transition: opacity 300ms, transform 300ms;
            }
        `}</style>
    );
}
