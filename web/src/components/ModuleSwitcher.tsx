import React from 'react';
import type { ModuleDefinition, RatingModuleId } from '../lib/modules';
import { BooksIcon, FilmIcon, GamepadIcon } from './Icons';

export function ModuleIcon({ id, size = 16 }: { id: RatingModuleId; size?: number }) {
  if (id === 'movies') return <FilmIcon size={size} />;
  if (id === 'games') return <GamepadIcon size={size} />;
  return <BooksIcon size={size} />;
}

interface ModuleSwitcherProps {
  modules: ModuleDefinition[];
  activeModuleId: RatingModuleId;
  queueCounts: Record<RatingModuleId, number>;
  onSelect: (id: RatingModuleId) => void;
}

export const ModuleSwitcher: React.FC<ModuleSwitcherProps> = ({
  modules,
  activeModuleId,
  queueCounts,
  onSelect,
}) => {
  if (modules.length <= 1) return null;

  return (
    <div className="module-switcher" role="tablist" aria-label="Rating modules">
      {modules.map((mod) => {
        const selected = mod.id === activeModuleId;
        const count = queueCounts[mod.id] ?? 0;
        return (
          <button
            key={mod.id}
            type="button"
            role="tab"
            aria-selected={selected}
            className={`module-pill ${selected ? 'active' : ''}`}
            onClick={() => onSelect(mod.id)}
          >
            <ModuleIcon id={mod.id} size={15} />
            <span>{mod.shortName}</span>
            {count > 0 && <span className={`module-badge ${selected ? 'on-active' : ''}`}>{count}</span>}
          </button>
        );
      })}
    </div>
  );
};
