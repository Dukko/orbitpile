import React, { useState } from 'react';
import type { ModuleDefinition } from '../lib/modules';
import { SealCheckIcon } from './Icons';

interface AddItemModalProps {
  moduleDef: ModuleDefinition;
  onClose: () => void;
  onAdd: (title: string, creator: string, detail: string, rateNow: boolean) => void;
}

export const AddItemModal: React.FC<AddItemModalProps> = ({ moduleDef, onClose, onAdd }) => {
  const [title, setTitle] = useState('');
  const [creator, setCreator] = useState('');
  const [detail, setDetail] = useState('');
  const canSave = title.trim().length > 0;
  const noun = moduleDef.itemNounSingular;
  const capNoun = noun.charAt(0).toUpperCase() + noun.slice(1);
  const placeholderDetail =
    moduleDef.id === 'movies'
      ? 'Optional (e.g. 2026, 118 min)'
      : moduleDef.id === 'games'
        ? 'Optional (e.g. 24 hr, PC)'
        : 'Optional details';

  return (
    <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label={`Add ${noun}`} onClick={onClose}>
      <div className="modal-sheet" onClick={(e) => e.stopPropagation()}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 14 }}>
          <h2 style={{ margin: 0, fontSize: '1.15rem', fontWeight: 800 }}>Add {capNoun}</h2>
          <button type="button" className="text-btn" onClick={onClose}>
            Cancel
          </button>
        </div>

        <div className="zine-card" style={{ padding: 14, marginBottom: 14 }}>
          <div className="field">
            <label htmlFor="add-media-title">{capNoun} title</label>
            <input
              id="add-media-title"
              type="text"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder={`Enter ${noun} title`}
              autoFocus
            />
          </div>
          <div className="field">
            <label htmlFor="add-media-creator">{moduleDef.creatorLabel}</label>
            <input
              id="add-media-creator"
              type="text"
              value={creator}
              onChange={(e) => setCreator(e.target.value)}
              placeholder={moduleDef.creatorLabel}
            />
          </div>
          <div className="field" style={{ marginBottom: 0 }}>
            <label htmlFor="add-media-detail">Details</label>
            <input
              id="add-media-detail"
              type="text"
              value={detail}
              onChange={(e) => setDetail(e.target.value)}
              placeholder={placeholderDetail}
            />
          </div>
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
          <button
            type="button"
            className="btn-primary"
            disabled={!canSave}
            onClick={() => onAdd(title.trim(), creator.trim(), detail.trim(), true)}
          >
            <SealCheckIcon size={17} />
            Add &amp; Rate Now
          </button>
          <button
            type="button"
            className="btn-secondary"
            style={{ width: '100%' }}
            disabled={!canSave}
            onClick={() => onAdd(title.trim(), creator.trim(), detail.trim(), false)}
          >
            Add to Queue
          </button>
        </div>
      </div>
    </div>
  );
};
