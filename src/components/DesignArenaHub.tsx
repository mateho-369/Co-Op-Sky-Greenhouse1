import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  Box,
  Check,
  ChevronLeft,
  ChevronRight,
  Copy,
  Download,
  ExternalLink,
  Image as ImageIcon,
  Maximize2,
  RotateCcw,
  Search,
  Upload,
  X,
} from 'lucide-react';
import {
  DESIGN_ARENA_ITEMS,
  STUDIO_GALLERY_SHEETS,
  type AssetCategory,
  type DesignArenaAssetItem,
} from '../data/designArenaAssets';
import { GlbResultViewer } from './GlbResultViewer';

interface DesignArenaHubProps {
  onClose: () => void;
}

const STORAGE_KEY = 'skygreenhouse_designarena_done_v3';
const PREV_STORAGE_KEY = 'skygreenhouse_designarena_done_v2';

type CategoryFilter = 'all' | AssetCategory;
type StatusFilter = 'all' | 'todo' | 'done';
type HubTab = 'queue' | 'gallery';

const FORCE_DEFAULTS_ON_MIGRATE = new Set([
  'tool_celestial_blade',
  'boss_crystal_golem',
  'pet_drake',
  'pet_dragon',
  'pet_void_dragon',
]);

function buildInitialChecked(): Record<string, boolean> {
  const defaults = Object.fromEntries(DESIGN_ARENA_ITEMS.map((item) => [item.id, item.defaultDone]));
  if (typeof window === 'undefined') return defaults;
  try {
    const raw = window.localStorage.getItem(STORAGE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw) as Record<string, unknown>;
      const merged: Record<string, boolean> = { ...defaults };
      for (const item of DESIGN_ARENA_ITEMS) {
        if (typeof parsed[item.id] === 'boolean') {
          merged[item.id] = parsed[item.id] as boolean;
        }
      }
      return merged;
    }
    const prevRaw = window.localStorage.getItem(PREV_STORAGE_KEY);
    if (prevRaw) {
      const prevParsed = JSON.parse(prevRaw) as Record<string, unknown>;
      const migrated: Record<string, boolean> = { ...defaults };
      for (const item of DESIGN_ARENA_ITEMS) {
        if (!FORCE_DEFAULTS_ON_MIGRATE.has(item.id) && typeof prevParsed[item.id] === 'boolean') {
          migrated[item.id] = prevParsed[item.id] as boolean;
        }
      }
      return migrated;
    }
    return defaults;
  } catch {
    return defaults;
  }
}

const CATEGORY_LABEL: Record<AssetCategory, string> = {
  tool: 'Tools & Relics',
  pet: 'Pets',
  boss: 'Boss',
  fruit: 'Fruits & Ores',
  house: 'Houses & World',
};

export const DesignArenaHub: React.FC<DesignArenaHubProps> = ({ onClose }) => {
  const [hubTab, setHubTab] = useState<HubTab>('queue');
  const [checkedMap, setCheckedMap] = useState<Record<string, boolean>>(buildInitialChecked);
  const [categoryFilter, setCategoryFilter] = useState<CategoryFilter>('all');
  const [statusFilter, setStatusFilter] = useState<StatusFilter>('all');
  const [searchQuery, setSearchQuery] = useState<string>('');
  const [selectedId, setSelectedId] = useState<string>(() => {
    const initial = buildInitialChecked();
    const firstTodo = DESIGN_ARENA_ITEMS.find((i) => !initial[i.id]);
    return firstTodo ? firstTodo.id : DESIGN_ARENA_ITEMS[0].id;
  });
  const [copiedId, setCopiedId] = useState<string | null>(null);
  const [brokenImages, setBrokenImages] = useState<Record<string, boolean>>({});
  const [lightbox, setLightbox] = useState<{ src: string; title: string } | null>(null);
  const [pictureMode, setPictureMode] = useState<'compare' | 'result' | 'default'>('compare');
  const [resultMediaMode, setResultMediaMode] = useState<'3d' | 'render'>('3d');
  const [localGlbUrls, setLocalGlbUrls] = useState<Record<string, string>>({});
  const localGlbUrlsRef = useRef<Record<string, string>>({});

  useEffect(() => {
    localGlbUrlsRef.current = localGlbUrls;
  }, [localGlbUrls]);

  useEffect(() => {
    return () => {
      Object.values(localGlbUrlsRef.current).forEach((u) => URL.revokeObjectURL(u));
    };
  }, []);

  useEffect(() => {
    try {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(checkedMap));
    } catch {
      // Ignore private-mode storage errors
    }
  }, [checkedMap]);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        if (lightbox) {
          setLightbox(null);
        } else {
          onClose();
        }
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [lightbox, onClose]);

  const doneCount = useMemo(
    () => DESIGN_ARENA_ITEMS.filter((item) => Boolean(checkedMap[item.id])).length,
    [checkedMap],
  );
  const totalCount = DESIGN_ARENA_ITEMS.length;
  const todoCount = totalCount - doneCount;
  const progressPct = Math.round((doneCount / totalCount) * 100);

  const filteredItems = useMemo(() => {
    const q = searchQuery.trim().toLowerCase();
    return DESIGN_ARENA_ITEMS.filter((item) => {
      if (categoryFilter !== 'all' && item.category !== categoryFilter) return false;
      const isDone = Boolean(checkedMap[item.id]);
      if (statusFilter === 'done' && !isDone) return false;
      if (statusFilter === 'todo' && isDone) return false;
      if (!q) return true;
      return (
        item.title.toLowerCase().includes(q) ||
        item.khmerLabel.toLowerCase().includes(q) ||
        item.robloxCustomName.toLowerCase().includes(q) ||
        item.assetIdSlot.toLowerCase().includes(q)
      );
    });
  }, [categoryFilter, checkedMap, searchQuery, statusFilter]);

  const activeItem: DesignArenaAssetItem = useMemo(() => {
    return (
      filteredItems.find((item) => item.id === selectedId) ||
      DESIGN_ARENA_ITEMS.find((item) => item.id === selectedId) ||
      filteredItems[0] ||
      DESIGN_ARENA_ITEMS[0]
    );
  }, [filteredItems, selectedId]);

  const activeIndex = DESIGN_ARENA_ITEMS.findIndex((i) => i.id === activeItem.id);
  const isActiveDone = Boolean(checkedMap[activeItem.id]);
  const activeGlbUrl = localGlbUrls[activeItem.id] || activeItem.glbUrl;

  const handleLocalGlbPick = (id: string, file?: File | null) => {
    if (!file) return;
    const objectUrl = URL.createObjectURL(file);
    setLocalGlbUrls((prev) => {
      if (prev[id]) URL.revokeObjectURL(prev[id]);
      return { ...prev, [id]: objectUrl };
    });
    setResultMediaMode('3d');
    setPictureMode('compare');
  };

  const toggleDone = (id: string) => {
    setCheckedMap((prev) => ({ ...prev, [id]: !prev[id] }));
  };

  const resetDefaults = () => {
    const fresh = Object.fromEntries(DESIGN_ARENA_ITEMS.map((item) => [item.id, item.defaultDone]));
    setCheckedMap(fresh);
  };

  const jumpNextTodo = () => {
    const after = DESIGN_ARENA_ITEMS.slice(activeIndex + 1).find((item) => !checkedMap[item.id]);
    const wrap = DESIGN_ARENA_ITEMS.find((item) => !checkedMap[item.id]);
    const target = after || wrap;
    if (target) {
      setCategoryFilter('all');
      setStatusFilter('all');
      setSelectedId(target.id);
    }
  };

  const handleCopyPrompt = (item: DesignArenaAssetItem) => {
    navigator.clipboard?.writeText(item.prompt).catch(() => undefined);
    setCopiedId(item.id);
    window.setTimeout(() => setCopiedId((cur) => (cur === item.id ? null : cur)), 1800);
  };

  const markImageBroken = (id: string) => {
    setBrokenImages((prev) => ({ ...prev, [id]: true }));
  };

  return (
    <div
      className="fixed inset-0 z-50 overflow-y-auto bg-[#f5f6f3] text-[#171c19] select-text"
      role="dialog"
      aria-modal="true"
      aria-label="DesignArena 3D Asset Studio"
    >
      {/* Responsive Studio Header: 2 clean rows on narrow mobile, 1-row 3-zone bar on md+ desktop */}
      <header className="sticky top-0 z-20 border-b border-neutral-200 bg-white/95 backdrop-blur-sm">
        <div className="mx-auto flex max-w-[1380px] flex-wrap items-center justify-between gap-x-4 gap-y-2 px-4 py-3 sm:px-6 md:flex-nowrap md:gap-8">
          <div className="font-display text-base sm:text-lg font-bold tracking-tight text-[#171c19] whitespace-nowrap shrink-0">
            Co-Op Sky Greenhouse
          </div>

          <nav
            className="order-3 flex w-full items-center gap-5 border-t border-neutral-100 pt-2 text-sm font-medium md:order-none md:w-auto md:gap-6 md:border-t-0 md:pt-0"
            aria-label="Studio Sections"
          >
            <button
              type="button"
              onClick={() => setHubTab('queue')}
              className={`cursor-pointer border-b-2 pb-0.5 transition-colors whitespace-nowrap shrink-0 ${
                hubTab === 'queue'
                  ? 'border-[#14532d] text-[#14532d] font-semibold'
                  : 'border-transparent text-neutral-600 hover:text-neutral-900'
              }`}
            >
              DesignArena Queue ({totalCount})
            </button>
            <button
              type="button"
              onClick={() => setHubTab('gallery')}
              className={`cursor-pointer border-b-2 pb-0.5 transition-colors whitespace-nowrap shrink-0 ${
                hubTab === 'gallery'
                  ? 'border-[#14532d] text-[#14532d] font-semibold'
                  : 'border-transparent text-neutral-600 hover:text-neutral-900'
              }`}
            >
              Concept Gallery ({STUDIO_GALLERY_SHEETS.length})
            </button>
          </nav>

          <button
            type="button"
            onClick={onClose}
            className="cursor-pointer rounded-lg bg-[#14532d] px-3.5 py-2 text-xs font-semibold text-white transition-colors hover:bg-[#104224] whitespace-nowrap shrink-0 sm:px-4"
          >
            Back to 3D Game
          </button>
        </div>
      </header>

      <main className="mx-auto max-w-[1380px] px-4 py-6 sm:px-6">
        {hubTab === 'queue' ? (
          <div className="space-y-5">
            {/* Progress & Controls Strip */}
            <section className="rounded-xl border border-neutral-200 bg-white p-4 sm:p-5">
              <div className="flex flex-wrap items-end justify-between gap-4">
                <div>
                  <h1 className="font-display text-2xl font-bold text-[#171c19] [text-wrap:balance]">
                    3D Asset Checklist &amp; DesignArena Prompts
                  </h1>
                  <p className="mt-1 text-sm text-neutral-600">
                    ទាញយករូបភាពគំរូ និង Copy Prompt ខាងក្រោម ដើម្បីដាក់ចូល DesignArena ម្តងមួយៗ រួចគូសប្រអប់ធីកពេលរួចរាល់។
                  </p>
                </div>

                <div className="flex flex-wrap items-center gap-3 text-sm font-mono-num">
                  <span className="font-semibold text-[#14532d]">{doneCount} / {totalCount} Done</span>
                  <span className="text-neutral-300" aria-hidden="true">·</span>
                  <span className="font-medium text-amber-800">{todoCount} Remaining</span>
                  <span className="text-neutral-300" aria-hidden="true">·</span>
                  <span className="text-neutral-600">{progressPct}%</span>
                  <button
                    type="button"
                    onClick={resetDefaults}
                    title="Restore default check state"
                    className="sm:ml-2 inline-flex cursor-pointer items-center gap-1.5 rounded-lg border border-neutral-200 bg-neutral-50 px-3 py-1.5 text-xs font-sans font-medium text-neutral-700 hover:bg-neutral-100 whitespace-nowrap shrink-0"
                  >
                    <RotateCcw className="h-3.5 w-3.5" />
                    Reset
                  </button>
                </div>
              </div>

              {/* Clean hairline progress bar */}
              <div className="mt-3.5 h-2 w-full overflow-hidden rounded-full bg-neutral-100">
                <div
                  className="h-full bg-[#14532d] transition-[transform] duration-300 origin-left"
                  style={{ width: `${progressPct}%` }}
                />
              </div>

              {/* Toolbar Filters & Search */}
              <div className="mt-4 flex flex-wrap items-center justify-between gap-3 border-t border-neutral-100 pt-4">
                <div className="flex flex-wrap items-center gap-2">
                  <div className="flex flex-wrap items-center gap-1 rounded-lg bg-neutral-100 p-1">
                    {(
                      [
                        ['all', 'All Items'],
                        ['tool', 'Tools'],
                        ['pet', 'Pets'],
                        ['boss', 'Bosses'],
                        ['fruit', 'Fruits & Ores'],
                        ['house', 'Houses'],
                      ] as const
                    ).map(([key, label]) => (
                      <button
                        key={key}
                        type="button"
                        onClick={() => setCategoryFilter(key)}
                        className={`cursor-pointer rounded-md px-2.5 py-1.5 text-xs font-medium transition-colors whitespace-nowrap shrink-0 ${
                          categoryFilter === key
                            ? 'bg-white text-neutral-900 shadow-xs'
                            : 'text-neutral-600 hover:text-neutral-900'
                        }`}
                      >
                        {label}
                      </button>
                    ))}
                  </div>

                  <div className="flex items-center gap-1 rounded-lg bg-neutral-100 p-1">
                    {(
                      [
                        ['all', 'All'],
                        ['todo', 'Todo'],
                        ['done', 'Done'],
                      ] as const
                    ).map(([key, label]) => (
                      <button
                        key={key}
                        type="button"
                        onClick={() => setStatusFilter(key)}
                        className={`cursor-pointer rounded-md px-3 py-1.5 text-xs font-medium transition-colors whitespace-nowrap shrink-0 ${
                          statusFilter === key
                            ? 'bg-white text-neutral-900 shadow-xs'
                            : 'text-neutral-600 hover:text-neutral-900'
                        }`}
                      >
                        {label}
                      </button>
                    ))}
                  </div>
                </div>

                <div className="flex w-full sm:w-auto flex-wrap items-center gap-2">
                  <div className="relative w-full sm:w-auto">
                    <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-neutral-400" />
                    <input
                      type="search"
                      value={searchQuery}
                      onChange={(e) => setSearchQuery(e.target.value)}
                      placeholder="Search boss, pet, slot..."
                      aria-label="Search 3D assets"
                      className="w-full sm:w-56 rounded-lg border border-neutral-200 bg-neutral-50 py-1.5 pl-9 pr-3 text-sm text-neutral-900 placeholder:text-neutral-400 focus:border-[#14532d] focus:bg-white focus:outline-none"
                    />
                  </div>
                  {todoCount > 0 && (
                    <button
                      type="button"
                      onClick={jumpNextTodo}
                      className="cursor-pointer rounded-lg border border-[#14532d]/25 bg-[#14532d]/8 px-3 py-1.5 text-xs font-semibold text-[#14532d] hover:bg-[#14532d]/14 whitespace-nowrap shrink-0"
                    >
                      Next Unchecked →
                    </button>
                  )}
                </div>
              </div>
            </section>

            {/* 2-Column Workspace: Queue List + Active One-by-One Detail */}
            <div className="grid grid-cols-1 gap-5 lg:grid-cols-[360px_minmax(0,1fr)] items-start">
              {/* Left Column: Interactive Checklist Queue */}
              <aside
                className="rounded-xl border border-neutral-200 bg-white overflow-hidden"
                aria-label="Asset checklist"
              >
                <div className="border-b border-neutral-200 px-4 py-3 flex items-center justify-between text-xs font-medium text-neutral-500">
                  <span>One-by-One Queue</span>
                  <span className="font-mono-num">{filteredItems.length} shown</span>
                </div>

                {filteredItems.length === 0 ? (
                  <div className="p-6 text-center text-sm text-neutral-500">
                    <p>No assets match your current filter.</p>
                    <button
                      type="button"
                      onClick={() => {
                        setCategoryFilter('all');
                        setStatusFilter('all');
                        setSearchQuery('');
                      }}
                      className="mt-3 cursor-pointer rounded-lg border border-neutral-200 px-3 py-1.5 text-xs font-semibold text-neutral-700 hover:bg-neutral-50"
                    >
                      Clear Filters
                    </button>
                  </div>
                ) : (
                  <ul className="max-h-[260px] lg:max-h-[680px] divide-y divide-neutral-100 overflow-y-auto">
                    {filteredItems.map((item) => {
                      const isDone = Boolean(checkedMap[item.id]);
                      const isSelected = activeItem.id === item.id;
                      return (
                        <li
                          key={item.id}
                          className={`flex items-center gap-2.5 px-3 py-2.5 transition-colors ${
                            isSelected ? 'bg-[#edf5ef]' : 'hover:bg-neutral-50'
                          }`}
                        >
                          <label
                            className="flex h-10 w-10 shrink-0 cursor-pointer items-center justify-center rounded-lg hover:bg-black/5"
                            title={`Mark ${item.title} as ${isDone ? 'todo' : 'done'}`}
                          >
                            <input
                              type="checkbox"
                              checked={isDone}
                              onChange={() => toggleDone(item.id)}
                              aria-label={`Mark ${item.title} complete`}
                              className="h-4.5 w-4.5 cursor-pointer rounded accent-[#14532d]"
                            />
                          </label>

                          <button
                            type="button"
                            onClick={() => setSelectedId(item.id)}
                            className="flex min-w-0 flex-1 cursor-pointer items-center gap-3 text-left"
                          >
                            <div className="h-11 w-11 shrink-0 overflow-hidden rounded-lg border border-neutral-200 bg-neutral-100 flex items-center justify-center">
                              {brokenImages[item.id] ? (
                                <span className="font-mono-num text-[11px] font-semibold text-neutral-500">
                                  #{String(item.step).padStart(2, '0')}
                                </span>
                              ) : (
                                <img
                                  src={item.image}
                                  alt={item.title}
                                  referrerPolicy="no-referrer"
                                  onError={() => markImageBroken(item.id)}
                                  className="h-full w-full object-cover"
                                />
                              )}
                            </div>

                            <div className="min-w-0 flex-1">
                              <div className="flex items-center justify-between gap-2">
                                <span
                                  className={`truncate text-sm font-semibold ${
                                    isDone ? 'text-neutral-500 line-through' : 'text-neutral-900'
                                  }`}
                                >
                                  {item.title}
                                </span>
                                <span
                                  className={`shrink-0 text-[11px] font-mono-num font-semibold ${
                                    isDone ? 'text-[#14532d]' : 'text-amber-700'
                                  }`}
                                >
                                  {isDone ? 'Done' : 'Todo'}
                                </span>
                              </div>
                              <div className="truncate text-xs text-neutral-500">
                                <span className="font-mono-num">{String(item.step).padStart(2, '0')}</span>
                                {' · '}
                                {CATEGORY_LABEL[item.category]}
                                {' · '}
                                <span className="font-mono-num">{item.robloxCustomName}</span>
                              </div>
                            </div>
                          </button>
                        </li>
                      );
                    })}
                  </ul>
                )}
              </aside>

              {/* Right Column: Active One-by-One Prompt & Picture Panel */}
              <section
                className="rounded-xl border border-neutral-200 bg-white p-5 sm:p-6"
                aria-label="Selected asset prompt and reference image"
              >
                {/* Header & One-by-One Controls */}
                <div className="flex flex-wrap items-start justify-between gap-4 border-b border-neutral-200 pb-4">
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-center gap-2 text-xs text-neutral-500">
                      <span className="font-mono-num font-semibold text-neutral-700">
                        Step {String(activeItem.step).padStart(2, '0')} / {totalCount}
                      </span>
                      <span aria-hidden="true">·</span>
                      <span>{CATEGORY_LABEL[activeItem.category]}</span>
                      <span aria-hidden="true">·</span>
                      <span>{activeItem.khmerLabel}</span>
                    </div>
                    <h2 className="mt-1 font-display text-2xl font-bold text-[#171c19] [text-wrap:balance]">
                      {activeItem.title}
                    </h2>
                  </div>

                  <div className="flex flex-wrap items-center gap-2">
                    <label className="inline-flex cursor-pointer items-center gap-2 rounded-lg border border-neutral-200 bg-neutral-50 px-3.5 py-2 text-xs font-semibold text-neutral-800 hover:bg-neutral-100 whitespace-nowrap shrink-0">
                      <input
                        type="checkbox"
                        checked={isActiveDone}
                        onChange={() => toggleDone(activeItem.id)}
                        className="h-4 w-4 cursor-pointer accent-[#14532d]"
                      />
                      <span>{isActiveDone ? 'រួចរាល់ (Done)' : 'Mark Done'}</span>
                    </label>

                    <button
                      type="button"
                      disabled={activeIndex <= 0}
                      onClick={() => activeIndex > 0 && setSelectedId(DESIGN_ARENA_ITEMS[activeIndex - 1].id)}
                      className="inline-flex cursor-pointer items-center gap-1 rounded-lg border border-neutral-200 bg-white px-3 py-2 text-xs font-semibold text-neutral-700 hover:bg-neutral-50 disabled:cursor-not-allowed disabled:opacity-40 whitespace-nowrap shrink-0"
                    >
                      <ChevronLeft className="h-4 w-4" />
                      Prev
                    </button>
                    <button
                      type="button"
                      disabled={activeIndex >= DESIGN_ARENA_ITEMS.length - 1}
                      onClick={() =>
                        activeIndex < DESIGN_ARENA_ITEMS.length - 1 &&
                        setSelectedId(DESIGN_ARENA_ITEMS[activeIndex + 1].id)
                      }
                      className="inline-flex cursor-pointer items-center gap-1 rounded-lg border border-neutral-200 bg-white px-3 py-2 text-xs font-semibold text-neutral-700 hover:bg-neutral-50 disabled:cursor-not-allowed disabled:opacity-40 whitespace-nowrap shrink-0"
                    >
                      Next
                      <ChevronRight className="h-4 w-4" />
                    </button>
                  </div>
                </div>

                {/* Image + Roblox Metadata Row */}
                <div
                  className={`mt-5 grid grid-cols-1 gap-6 items-stretch ${
                    isActiveDone && pictureMode === 'compare'
                      ? 'md:grid-cols-[minmax(0,460px)_1fr]'
                      : 'md:grid-cols-[minmax(0,380px)_1fr]'
                  }`}
                >
                  <div className="flex flex-col gap-3">
                    {isActiveDone && (
                      <div className="flex items-center justify-between gap-2 rounded-lg border border-neutral-200 bg-neutral-50 p-1 text-xs">
                        <div className="flex items-center gap-1">
                          {(
                            [
                              ['compare', 'Default vs Result'],
                              ['result', '3D Result'],
                              ['default', 'Default'],
                            ] as const
                          ).map(([modeKey, modeLabel]) => (
                            <button
                              key={modeKey}
                              type="button"
                              onClick={() => setPictureMode(modeKey)}
                              className={`cursor-pointer rounded-md px-2.5 py-1 font-medium transition-colors whitespace-nowrap shrink-0 ${
                                pictureMode === modeKey
                                  ? 'bg-white text-[#14532d] font-semibold shadow-xs'
                                  : 'text-neutral-600 hover:text-neutral-900'
                              }`}
                            >
                              {modeLabel}
                            </button>
                          ))}
                        </div>

                        {pictureMode !== 'default' && activeGlbUrl && activeItem.resultImage && (
                          <div className="flex items-center gap-1 border-l border-neutral-200 pl-2">
                            <button
                              type="button"
                              onClick={() => setResultMediaMode('3d')}
                              className={`inline-flex cursor-pointer items-center gap-1 rounded-md px-2 py-1 text-[11px] font-medium transition-colors whitespace-nowrap shrink-0 ${
                                resultMediaMode === '3d'
                                  ? 'bg-[#14532d] text-white'
                                  : 'text-neutral-600 hover:bg-neutral-200/60'
                              }`}
                            >
                              <Box className="h-3 w-3" />
                              3D
                            </button>
                            <button
                              type="button"
                              onClick={() => setResultMediaMode('render')}
                              className={`inline-flex cursor-pointer items-center gap-1 rounded-md px-2 py-1 text-[11px] font-medium transition-colors whitespace-nowrap shrink-0 ${
                                resultMediaMode === 'render'
                                  ? 'bg-[#14532d] text-white'
                                  : 'text-neutral-600 hover:bg-neutral-200/60'
                              }`}
                            >
                              <ImageIcon className="h-3 w-3" />
                              Sheet
                            </button>
                          </div>
                        )}
                      </div>
                    )}

                    {/* Picture Panel(s): single Default when Todo, Default vs Result / Result when Done */}
                    {isActiveDone && pictureMode === 'compare' ? (
                      <div className="grid grid-cols-2 gap-3">
                        {/* Default Reference Panel */}
                        <div className="group relative flex aspect-square w-full items-center justify-center overflow-hidden rounded-xl border border-neutral-200 bg-[#eceee9]">
                          <span className="pointer-events-none absolute left-2 top-2 z-10 rounded-md bg-white/90 px-2 py-0.5 text-[10px] font-semibold text-neutral-700 shadow-xs">
                            Default
                          </span>
                          {brokenImages[activeItem.id] ? (
                            <div className="p-3 text-center text-xs text-neutral-500">
                              {activeItem.robloxCustomName}
                            </div>
                          ) : (
                            <>
                              <img
                                src={activeItem.image}
                                alt={`${activeItem.title} default reference`}
                                referrerPolicy="no-referrer"
                                onError={() => markImageBroken(activeItem.id)}
                                className="h-full w-full object-contain"
                              />
                              <button
                                type="button"
                                onClick={() =>
                                  setLightbox({ src: activeItem.image, title: `${activeItem.title} · Default Reference` })
                                }
                                aria-label="Expand default reference image"
                                className="cursor-pointer absolute right-2 top-2 rounded-md border border-neutral-300 bg-white/90 p-1.5 text-neutral-700 shadow-xs hover:bg-white"
                              >
                                <Maximize2 className="h-3.5 w-3.5" />
                              </button>
                            </>
                          )}
                        </div>

                        {/* 3D Result Panel */}
                        <div className="group relative flex aspect-square w-full items-center justify-center overflow-hidden rounded-xl border-2 border-[#14532d]/40 bg-[#e6ebe4]">
                          <span className="pointer-events-none absolute left-2 top-2 z-10 rounded-md bg-[#14532d] px-2 py-0.5 text-[10px] font-semibold text-white shadow-xs">
                            Result · 3D .GLB
                          </span>
                          {activeGlbUrl && (resultMediaMode === '3d' || !activeItem.resultImage) ? (
                            <>
                              <GlbResultViewer
                                glbUrl={activeGlbUrl}
                                title={activeItem.title}
                                fallbackImage={activeItem.resultImage}
                              />
                              {activeItem.resultImage && (
                                <button
                                  type="button"
                                  onClick={() =>
                                    setLightbox({
                                      src: activeItem.resultImage!,
                                      title: `${activeItem.title} · 3D GLB Result`,
                                    })
                                  }
                                  aria-label="Expand 3D result render"
                                  className="cursor-pointer absolute right-2 top-2 z-10 rounded-md border border-neutral-300 bg-white/90 p-1.5 text-neutral-700 shadow-xs hover:bg-white"
                                >
                                  <Maximize2 className="h-3.5 w-3.5" />
                                </button>
                              )}
                            </>
                          ) : activeItem.resultImage ? (
                            <>
                              <img
                                src={activeItem.resultImage}
                                alt={`${activeItem.title} 3D GLB result`}
                                referrerPolicy="no-referrer"
                                className="h-full w-full object-contain"
                              />
                              <button
                                type="button"
                                onClick={() =>
                                  setLightbox({
                                    src: activeItem.resultImage!,
                                    title: `${activeItem.title} · 3D GLB Result`,
                                  })
                                }
                                aria-label="Expand 3D result render"
                                className="cursor-pointer absolute right-2 top-2 z-10 rounded-md border border-neutral-300 bg-white/90 p-1.5 text-neutral-700 shadow-xs hover:bg-white"
                              >
                                <Maximize2 className="h-3.5 w-3.5" />
                              </button>
                            </>
                          ) : (
                            <div className="flex flex-col items-center justify-center p-4 text-center">
                              <div className="mb-2 flex h-9 w-9 items-center justify-center rounded-full bg-[#14532d]/12 text-[#14532d]">
                                <Check className="h-5 w-5" />
                              </div>
                              <div className="text-xs font-bold text-[#14532d]">Marked Done</div>
                              <p className="mt-1 text-[11px] leading-snug text-neutral-600">
                                រួចរាល់ — ដាក់ឯកសារ .GLB ដើម្បីមើលលទ្ធផល 3D
                              </p>
                              <label className="mt-2.5 inline-flex cursor-pointer items-center gap-1 rounded-md border border-[#14532d]/30 bg-white px-2.5 py-1 text-[11px] font-semibold text-[#14532d] hover:bg-[#14532d]/8">
                                <Upload className="h-3 w-3" />
                                Preview .GLB
                                <input
                                  type="file"
                                  accept=".glb,.gltf"
                                  className="hidden"
                                  onChange={(e) => handleLocalGlbPick(activeItem.id, e.target.files?.[0])}
                                />
                              </label>
                            </div>
                          )}
                        </div>
                      </div>
                    ) : isActiveDone && pictureMode === 'result' ? (
                      <div className="group relative flex aspect-square w-full items-center justify-center overflow-hidden rounded-xl border-2 border-[#14532d]/40 bg-[#e6ebe4]">
                        <span className="pointer-events-none absolute left-2.5 top-2.5 z-10 rounded-md bg-[#14532d] px-2.5 py-1 text-[11px] font-semibold text-white shadow-xs">
                          Result · 3D .GLB
                        </span>
                        {activeGlbUrl && (resultMediaMode === '3d' || !activeItem.resultImage) ? (
                          <GlbResultViewer
                            glbUrl={activeGlbUrl}
                            title={activeItem.title}
                            fallbackImage={activeItem.resultImage}
                          />
                        ) : activeItem.resultImage ? (
                          <>
                            <img
                              src={activeItem.resultImage}
                              alt={`${activeItem.title} 3D GLB result`}
                              referrerPolicy="no-referrer"
                              className="h-full w-full object-contain"
                            />
                            <button
                              type="button"
                              onClick={() =>
                                setLightbox({
                                  src: activeItem.resultImage!,
                                  title: `${activeItem.title} · 3D GLB Result`,
                                })
                              }
                              aria-label="Expand 3D result render"
                              className="cursor-pointer absolute right-2.5 top-2.5 z-10 rounded-lg border border-neutral-300 bg-white/90 p-2 text-neutral-700 shadow-xs hover:bg-white"
                            >
                              <Maximize2 className="h-4 w-4" />
                            </button>
                          </>
                        ) : (
                          <div className="flex flex-col items-center justify-center p-6 text-center">
                            <div className="mb-2 flex h-10 w-10 items-center justify-center rounded-full bg-[#14532d]/12 text-[#14532d]">
                              <Check className="h-5 w-5" />
                            </div>
                            <div className="text-sm font-bold text-[#14532d]">Marked Done</div>
                            <p className="mt-1 text-xs text-neutral-600">
                              ជ្រើសរើសឯកសារ .GLB ពីម៉ាស៊ីនរបស់អ្នក ដើម្បីមើលលទ្ធផល 3D
                            </p>
                            <label className="mt-3 inline-flex cursor-pointer items-center gap-1.5 rounded-lg border border-[#14532d]/30 bg-white px-3 py-1.5 text-xs font-semibold text-[#14532d] hover:bg-[#14532d]/8">
                              <Upload className="h-3.5 w-3.5" />
                              Preview Local .GLB
                              <input
                                type="file"
                                accept=".glb,.gltf"
                                className="hidden"
                                onChange={(e) => handleLocalGlbPick(activeItem.id, e.target.files?.[0])}
                              />
                            </label>
                          </div>
                        )}
                      </div>
                    ) : (
                      <div className="group relative flex aspect-square w-full items-center justify-center overflow-hidden rounded-xl border border-neutral-200 bg-[#eceee9]">
                        {isActiveDone && (
                          <span className="pointer-events-none absolute left-2.5 top-2.5 z-10 rounded-md bg-white/90 px-2.5 py-0.5 text-[11px] font-semibold text-neutral-700 shadow-xs">
                            Default Reference
                          </span>
                        )}
                        {brokenImages[activeItem.id] ? (
                          <div className="flex flex-col items-center justify-center p-6 text-center">
                            <div className="font-mono-num text-sm font-bold text-neutral-600">
                              {activeItem.robloxCustomName}
                            </div>
                            <p className="mt-1 text-xs text-neutral-500">Preview image unavailable</p>
                          </div>
                        ) : (
                          <>
                            <img
                              src={activeItem.image}
                              alt={`${activeItem.title} studio reference`}
                              referrerPolicy="no-referrer"
                              onError={() => markImageBroken(activeItem.id)}
                              className="h-full w-full object-contain"
                            />
                            <button
                              type="button"
                              onClick={() => setLightbox({ src: activeItem.image, title: activeItem.title })}
                              aria-label="Expand reference image"
                              className="cursor-pointer absolute right-2.5 top-2.5 rounded-lg border border-neutral-300 bg-white/90 p-2 text-neutral-700 opacity-90 shadow-xs transition-opacity hover:bg-white hover:opacity-100"
                            >
                              <Maximize2 className="h-4 w-4" />
                            </button>
                          </>
                        )}
                      </div>
                    )}

                    <div className="flex flex-wrap items-center gap-2">
                      {isActiveDone && activeGlbUrl && (
                        <a
                          href={activeGlbUrl}
                          download={`${activeItem.robloxCustomName}.glb`}
                          className="inline-flex flex-1 cursor-pointer items-center justify-center gap-2 rounded-lg bg-[#14532d] px-4 py-2.5 text-xs font-semibold text-white transition-colors hover:bg-[#104224] whitespace-nowrap shrink-0"
                        >
                          <Download className="h-4 w-4" />
                          Download .GLB
                        </a>
                      )}
                      <a
                        href={activeItem.image}
                        download={activeItem.imageDownloadName}
                        className={`inline-flex flex-1 cursor-pointer items-center justify-center gap-2 rounded-lg px-4 py-2.5 text-xs font-semibold transition-colors whitespace-nowrap shrink-0 ${
                          isActiveDone && activeGlbUrl
                            ? 'border border-neutral-200 bg-white text-neutral-800 hover:bg-neutral-50'
                            : 'bg-[#14532d] text-white hover:bg-[#104224]'
                        }`}
                      >
                        <Download className="h-4 w-4" />
                        Download Picture
                      </a>
                      <a
                        href="https://intelligence.ai/"
                        target="_blank"
                        rel="noreferrer"
                        className="inline-flex cursor-pointer items-center justify-center gap-1.5 rounded-lg border border-neutral-200 bg-white px-3.5 py-2.5 text-xs font-semibold text-neutral-700 hover:bg-neutral-50 whitespace-nowrap shrink-0"
                      >
                        DesignArena
                        <ExternalLink className="h-3.5 w-3.5" />
                      </a>
                    </div>
                  </div>

                  {/* Prompt + Specs Column */}
                  <div className="flex flex-col justify-between gap-4">
                    <div className="space-y-3 text-sm">
                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 border-b border-neutral-100 pb-3">
                        <div>
                          <div className="text-xs text-neutral-500">CustomAssets Name</div>
                          <div className="mt-0.5 font-mono-num text-sm font-semibold text-neutral-900 break-all">
                            {activeItem.robloxCustomName}
                          </div>
                        </div>
                        <div>
                          <div className="text-xs text-neutral-500">AssetIds Config Slot</div>
                          <div className="mt-0.5 font-mono-num text-sm font-semibold text-neutral-900 break-all">
                            {activeItem.assetIdSlot}
                          </div>
                        </div>
                      </div>

                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 border-b border-neutral-100 pb-3">
                        <div>
                          <div className="text-xs text-neutral-500">Status &amp; Source</div>
                          <div className="mt-0.5 font-medium text-neutral-800">{activeItem.sourceLabel}</div>
                        </div>
                        <div>
                          <div className="text-xs text-neutral-500">Workspace Output Path</div>
                          <div className="mt-0.5 font-mono-num text-xs text-neutral-700 break-all">
                            {activeItem.workspacePath}
                          </div>
                        </div>
                      </div>

                      <div>
                        <div className="text-xs text-neutral-500">Technical Specs</div>
                        <div className="mt-0.5 font-mono-num text-xs text-neutral-700">{activeItem.specs}</div>
                      </div>
                    </div>

                    {/* Prompt Copy Block */}
                    <div className="flex flex-1 flex-col rounded-xl border border-neutral-200 bg-[#f8f9f7] p-4">
                      <div className="mb-2.5 flex items-center justify-between gap-3">
                        <span className="text-xs font-semibold text-neutral-800">
                          Prompt សម្រាប់ Copy ភ្ជាប់ជាមួយរូបភាពចូល DesignArena
                        </span>
                        <button
                          type="button"
                          onClick={() => handleCopyPrompt(activeItem)}
                          className="inline-flex cursor-pointer items-center gap-1.5 rounded-lg bg-[#14532d] px-3 py-1.5 text-xs font-semibold text-white transition-colors hover:bg-[#104224] whitespace-nowrap shrink-0"
                        >
                          {copiedId === activeItem.id ? (
                            <>
                              <Check className="h-3.5 w-3.5" />
                              Copied
                            </>
                          ) : (
                            <>
                              <Copy className="h-3.5 w-3.5" />
                              Copy Prompt
                            </>
                          )}
                        </button>
                      </div>
                      <pre className="flex-1 whitespace-pre-wrap break-words font-mono-num text-xs leading-relaxed text-neutral-800 select-text">
                        {activeItem.prompt}
                      </pre>
                    </div>
                  </div>
                </div>
              </section>
            </div>
          </div>
        ) : (
          /* Studio Concept & Asset Gallery Tab */
          <section className="space-y-4">
            <div className="flex flex-wrap items-end justify-between gap-3">
              <div>
                <h1 className="font-display text-2xl font-bold text-[#171c19]">
                  Concept &amp; Preview Gallery
                </h1>
                <p className="mt-1 text-sm text-neutral-600">
                  រូបភាព Concept និង Render ម៉ូដែល 3D ទាំងអស់ក្នុងគម្រោង — ចុចលើរូបភាពដើម្បីពង្រីកមើល។
                </p>
              </div>
              <span className="font-mono-num text-xs text-neutral-500">
                {STUDIO_GALLERY_SHEETS.length} Artwork Sheets
              </span>
            </div>

            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3">
              {STUDIO_GALLERY_SHEETS.map((sheet) => (
                <article
                  key={sheet.id}
                  className="overflow-hidden rounded-xl border border-neutral-200 bg-white"
                >
                  <button
                    type="button"
                    onClick={() => setLightbox({ src: sheet.image, title: sheet.title })}
                    className="block aspect-video w-full cursor-zoom-in overflow-hidden bg-neutral-100"
                  >
                    <img
                      src={sheet.image}
                      alt={sheet.title}
                      referrerPolicy="no-referrer"
                      className="h-full w-full object-cover transition-transform duration-200 hover:scale-[1.02]"
                    />
                  </button>
                  <div className="p-4">
                    <div className="text-xs font-medium text-neutral-500">{sheet.kind}</div>
                    <h2 className="mt-0.5 text-base font-bold text-neutral-900">{sheet.title}</h2>
                    <p className="mt-1 text-xs leading-relaxed text-neutral-600">{sheet.caption}</p>
                  </div>
                </article>
              ))}
            </div>
          </section>
        )}
      </main>

      {/* Clean Lightbox Modal */}
      {lightbox && (
        <div
          className="fixed inset-0 z-[60] flex items-center justify-center bg-black/80 p-6"
          onClick={() => setLightbox(null)}
          role="dialog"
          aria-modal="true"
          aria-label={lightbox.title}
        >
          <div className="relative max-h-[90vh] max-w-4xl" onClick={(e) => e.stopPropagation()}>
            <button
              type="button"
              onClick={() => setLightbox(null)}
              aria-label="Close expanded image"
              className="cursor-pointer absolute -right-2 -top-11 inline-flex items-center gap-1 rounded-lg bg-white/95 px-3 py-1.5 text-xs font-semibold text-neutral-900 shadow-sm hover:bg-white"
            >
              <X className="h-4 w-4" />
              Close
            </button>
            <img
              src={lightbox.src}
              alt={lightbox.title}
              referrerPolicy="no-referrer"
              className="max-h-[82vh] rounded-xl bg-white object-contain shadow-2xl"
            />
            <div className="mt-2.5 text-center text-sm font-medium text-white">{lightbox.title}</div>
          </div>
        </div>
      )}
    </div>
  );
};
