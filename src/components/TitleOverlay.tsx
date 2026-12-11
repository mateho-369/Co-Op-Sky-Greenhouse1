import React, { useState } from 'react';
import { StudioExportModal } from './StudioExportModal';

interface TitleOverlayProps {
  onStart: () => void;
  onOpenDesignArena: () => void;
}

export const TitleOverlay: React.FC<TitleOverlayProps> = ({ onStart, onOpenDesignArena }) => {
  const [studioView, setStudioView] = useState<'setup' | 'catalog' | null>(null);

  return (
    <div
      className="fixed inset-0 z-30 flex flex-col items-center justify-between px-6 py-7 pointer-events-none select-none"
      aria-label="Title screen"
    >
      {/* Top botanical conservatory masthead over live 3D flyover */}
      <div
        className="pointer-events-auto mt-1 max-w-xl w-full rounded-2xl px-8 py-6 text-center"
        style={{
          backgroundColor: 'rgba(250, 248, 243, 0.93)',
          border: '1px solid rgba(24, 36, 29, 0.14)',
          boxShadow: '0 18px 46px rgba(17, 29, 23, 0.18)',
        }}
      >
        <div className="mx-auto mb-3.5 flex items-center justify-center gap-3">
          <span className="h-px w-8 bg-[#c4a259]/70" />
          <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#183c2a] text-[#e7d093] shadow-sm">
            <svg
              viewBox="0 0 32 32"
              className="h-6 w-6"
              fill="none"
              xmlns="http://www.w3.org/2000/svg"
              aria-hidden="true"
            >
              <path
                d="M6 21C6 12.8 10.5 7.5 16 7.5C21.5 7.5 26 12.8 26 21H6Z"
                stroke="currentColor"
                strokeWidth="1.75"
              />
              <path d="M16 7.5V21M11 10.5V21M21 10.5V21M4 21H28M7 25H25" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" />
              <path
                d="M16 19.5V14M16 16.5C13.8 16.5 12.5 15 12.5 13.3C14.2 13.3 15.6 14.6 16 16.5ZM16 15.5C18.2 15.5 19.5 14 19.5 12.3C17.8 12.3 16.4 13.6 16 15.5Z"
                stroke="#8ce0ab"
                strokeWidth="1.5"
                strokeLinecap="round"
                strokeLinejoin="round"
              />
            </svg>
          </div>
          <span className="h-px w-8 bg-[#c4a259]/70" />
        </div>

        <h1 className="font-display text-3xl sm:text-4xl font-bold text-[#18241d] [text-wrap:balance]">
          Co-Op Sky Greenhouse
        </h1>
        <p className="mx-auto mt-2 max-w-md text-xs sm:text-sm font-medium leading-relaxed text-[#53635a]">
          Cultivate luminous sky crops, press artisan Sky Jam, summon companion flyers, trade with Maya, and expand your floating sanctuary.
        </p>
      </div>

      {/* Bottom primary entry dock leaving center 3D conservatory open */}
      <div
        className="pointer-events-auto mb-1 flex flex-col items-center gap-3 rounded-2xl px-7 py-4.5"
        style={{
          backgroundColor: 'rgba(250, 248, 243, 0.94)',
          border: '1px solid rgba(24, 36, 29, 0.14)',
          boxShadow: '0 16px 40px rgba(17, 29, 23, 0.18)',
        }}
      >
        <div className="flex flex-wrap items-center justify-center gap-3">
          <button
            type="button"
            data-start="true"
            onClick={onStart}
            className="cursor-pointer rounded-xl bg-[#1d6342] px-8 py-3 text-base font-semibold tracking-wide text-[#fbf9f4] shadow-sm transition-all hover:bg-[#175035] hover:-translate-y-0.5 active:translate-y-0 whitespace-nowrap shrink-0"
          >
            Enter Greenhouse
          </button>
          <button
            type="button"
            data-open-hub="true"
            onClick={onOpenDesignArena}
            className="cursor-pointer rounded-xl border border-[#14532d]/30 bg-[#14532d]/10 px-5 py-3 text-sm font-semibold text-[#14532d] shadow-sm transition-all hover:bg-[#14532d]/18 whitespace-nowrap shrink-0"
          >
            DesignArena 3D Prompts &amp; Checklist
          </button>
          <button
            type="button"
            onClick={() => setStudioView('setup')}
            className="cursor-pointer rounded-xl border border-[#18241d]/20 bg-[#efe9da] px-5 py-3 text-sm font-semibold text-[#18241d] shadow-sm transition-all hover:bg-[#e5decb] whitespace-nowrap shrink-0"
          >
            Roblox Studio &amp; Rojo Pack
          </button>
          <button
            type="button"
            onClick={() => setStudioView('catalog')}
            className="cursor-pointer rounded-xl border border-[#c4a259]/50 bg-[#162820] px-5 py-3 text-sm font-semibold text-[#e7d093] shadow-sm transition-all hover:bg-[#1e352b] whitespace-nowrap shrink-0"
          >
            All Items &amp; Pets (Roblox Look)
          </button>
        </div>

        <div className="text-[11px] sm:text-xs font-medium tracking-wide text-[#53635a] text-center">
          WASD Move &nbsp;·&nbsp; Click Plots &amp; Stalls &nbsp;·&nbsp; E Interact &nbsp;·&nbsp; Space Jump &nbsp;·&nbsp; Drag Orbit &nbsp;·&nbsp; P Pause
        </div>
      </div>

      {studioView && <StudioExportModal initialView={studioView} onClose={() => setStudioView(null)} />}
    </div>
  );
};
