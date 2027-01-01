import React, { useEffect, useState } from 'react';
import { fetchCoverObjectUrl, type ConnectionSettings } from '../lib/api';
import type { MediaItem } from '../lib/modules';
import { loadArtworkUrlCache, saveArtworkUrlCache } from '../lib/storage';
import { BookIcon, FilmIcon, GamepadIcon, HeadphonesIcon } from './Icons';

interface BookCoverProps {
  item: MediaItem;
  connection: ConnectionSettings | null;
  width?: number;
  height?: number;
  radius?: number;
}

const inflightArtwork = new Map<string, Promise<string | null>>();

function fetchGameArtworkUrl(title: string): Promise<string | null> {
  const key = title
    .toLowerCase()
    .replace(/[^a-z0-9 ]/g, '')
    .replace(/\s+/g, ' ')
    .trim();
  if (!key) return Promise.resolve(null);

  const cached = loadArtworkUrlCache();
  if (key in cached) {
    return Promise.resolve(cached[key] || null);
  }
  const existing = inflightArtwork.get(key);
  if (existing) return existing;

  const task = fetch(`/api/artwork/game?title=${encodeURIComponent(title)}`)
    .then(async (res) => {
      if (!res.ok) return null;
      const data = (await res.json()) as { url?: string | null };
      const url = typeof data.url === 'string' && data.url ? data.url : '';
      const latest = loadArtworkUrlCache();
      latest[key] = url;
      saveArtworkUrlCache(latest);
      return url || null;
    })
    .catch(() => null)
    .finally(() => {
      inflightArtwork.delete(key);
    });
  inflightArtwork.set(key, task);
  return task;
}

export const BookCover: React.FC<BookCoverProps> = ({ item, connection, width = 76, height = 112, radius = 9 }) => {
  const [src, setSrc] = useState<string | null>(item.coverImageURL ?? null);
  const [imgFailed, setImgFailed] = useState(false);
  const book = item.bookOrbitItem;

  useEffect(() => {
    let active = true;
    setImgFailed(false);

    if (item.coverImageURL) {
      setSrc(item.coverImageURL);
      return;
    }

    if (connection && book && book.bookId !== null && !item.demoCoverStyle) {
      fetchCoverObjectUrl(connection, book.bookId, book.coverVersion).then((url) => {
        if (active) setSrc(url);
      });
      return () => {
        active = false;
      };
    }

    if (item.moduleId === 'games' && item.refractId) {
      setSrc(null);
      fetchGameArtworkUrl(item.title).then((url) => {
        if (active && url) setSrc(url);
      });
      return () => {
        active = false;
      };
    }

    setSrc(null);
    return () => {
      active = false;
    };
  }, [connection, book, item.demoCoverStyle, item.coverImageURL, item.moduleId, item.refractId, item.title]);

  const style = item.demoCoverStyle;
  const bg = style?.baseHex ?? '#1F4E8C';
  const accent = style?.accentHex ?? '#F4C26B';
  const ink = style?.inkHex ?? '#FFFFFF';
  const padding = width >= 58 ? 8 : 5;
  const glyphSize = width >= 44 ? 14 : 11;
  const showImage = Boolean(src) && !imgFailed;

  return (
    <div
      className="book-cover"
      aria-hidden="true"
      style={{
        width: width === 78 ? 84 : width,
        height,
        borderRadius: radius,
        background: bg,
        color: ink,
        padding: showImage ? 0 : padding,
      }}
    >
      {showImage ? (
        <img src={src!} alt="" loading="lazy" decoding="async" onError={() => setImgFailed(true)} />
      ) : (
        <>
          <span
            className="cover-ring"
            style={{
              width: width * 0.85,
              height: width * 0.85,
              border: `${Math.max(2, Math.round(width * 0.06))}px solid ${accent}`,
              top: -height * 0.08,
              right: -width * 0.25,
            }}
          />
          {width >= 58 ? (
            <>
              <span className="cover-badge" style={{ color: accent }}>
                {style?.badgeText ?? item.moduleId}
              </span>
              <span className="cover-title">{item.title || 'Untitled'}</span>
            </>
          ) : (
            <span className="cover-glyph">
              {item.mediaKind === 'audiobook' ? (
                <HeadphonesIcon size={glyphSize} />
              ) : item.mediaKind === 'movie' ? (
                <FilmIcon size={glyphSize} />
              ) : item.mediaKind === 'game' ? (
                <GamepadIcon size={glyphSize} />
              ) : (
                <BookIcon size={glyphSize} />
              )}
            </span>
          )}
        </>
      )}
    </div>
  );
};
