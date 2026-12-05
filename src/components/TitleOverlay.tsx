import React from 'react';

interface TitleOverlayProps {
  onStart: () => void;
}

export const TitleOverlay: React.FC<TitleOverlayProps> = ({ onStart }) => {
  return (
    <div
      className="fixed inset-0 z-30 flex flex-col items-center justify-between px-6 py-8 pointer-events-none select-none"
      aria-label="Title screen"
    >
      {/* Top branding banner over live 3D sky greenhouse flyover */}
      <div
        className="pointer-events-auto mt-2 max-w-2xl w-full rounded-2xl px-8 py-6 text-center shadow-2xl"
        style={{
          backgroundColor: 'rgba(255, 248, 231, 0.94)',
          border: '3px solid #8b5a2b',
          boxShadow: '0 18px 40px rgba(45, 28, 12, 0.28)',
        }}
      >
        <div className="mx-auto mb-3 flex h-14 w-14 items-center justify-center rounded-xl bg-[#e6f7ea] border-2 border-[#4ab66a]">
          <svg
            viewBox="0 0 64 64"
            className="h-10 w-10"
            fill="none"
            xmlns="http://www.w3.org/2000/svg"
            aria-hidden="true"
          >
            <circle cx="48" cy="15" r="7" fill="#ffd76e" />
            <path
              d="M14 34C14 21 22 14 32 14C42 14 50 21 50 34H14Z"
              fill="#b4ebfa"
              stroke="#603c1e"
              strokeWidth="2.8"
            />
            <path d="M32 14V34M22 18V34M42 18V34" stroke="#603c1e" strokeWidth="2" />
            <rect x="11" y="34" width="42" height="10" rx="3" fill="#8b5a2b" />
            <rect x="15" y="44" width="34" height="6" rx="2" fill="#6ee787" />
            <path
              d="M32 34V24M32 28C28 28 25 25 25 22C28 22 31 24 32 28ZM32 26C36 26 39 23 39 20C36 20 33 22 32 26Z"
              stroke="#246b38"
              strokeWidth="2.5"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
          </svg>
        </div>

        <h1 className="font-display text-4xl sm:text-5xl font-bold tracking-tight text-[#4a2e16]">
          Co-Op Sky Greenhouse
        </h1>
        <p className="mt-2 text-sm sm:text-base font-medium text-[#6e4b2a]">
          Plant luminous sky crops, brew Sky Jam, summon flying pets, trade with Maya, and expand your floating island.
        </p>
      </div>

      {/* Bottom CTA & clean controls bar leaving center 3D scene open */}
      <div
        className="pointer-events-auto mb-2 flex flex-col items-center gap-3 rounded-2xl px-7 py-5 shadow-2xl"
        style={{
          backgroundColor: 'rgba(255, 248, 231, 0.94)',
          border: '3px solid #8b5a2b',
          boxShadow: '0 16px 36px rgba(45, 28, 12, 0.25)',
        }}
      >
        <button
          type="button"
          data-start="true"
          onClick={onStart}
          className="font-display cursor-pointer rounded-xl px-9 py-3.5 text-xl font-bold text-white transition-transform hover:scale-[1.03] active:scale-[0.98]"
          style={{
            backgroundColor: '#379c56',
            border: '2px solid #226638',
            boxShadow: '0 4px 0 #226638',
          }}
        >
          Enter Greenhouse
        </button>

        <div className="text-xs sm:text-sm font-semibold text-[#6e4b2a] text-center">
          WASD Move · Click Plots &amp; Stalls · E Interact · Space Jump · Drag Orbit · P Pause
        </div>
      </div>
    </div>
  );
};
