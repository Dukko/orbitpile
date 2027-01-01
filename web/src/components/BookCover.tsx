import React, { useEffect, useState } from 'react';
import { fetchCoverObjectUrl, type ConnectionSettings } from '../lib/api';
import type { MediaItem } from '../lib/modules';
import { BookIcon, FilmIcon, GamepadIcon, HeadphonesIcon } from './Icons';

interface BookCoverProps {
  item: MediaItem;
  connection: ConnectionSettings | null;
  width?: number;
  height?: number;
  radius?: number;
}

export const BookCover: React.FC<BookCoverProps> = ({ item, connection, width = 76, height = 112, radius = 9 }) => {
  const [src, setSrc] = useState<string | null>(null);
  const book = item.bookOrbitItem;

  useEffect(() => {
    let active = true;
    if (!connection || !book || book.bookId === null || item.demoCoverStyle) {
      setSrc(null);
      return;
    }
    fetchCoverObjectUrl(connection, book.bookId, book.coverVersion).then((url) => {
      if (active) setSrc(url);
    });
    return () => {
      active = false;
    };
  }, [connection, book, item.demoCoverStyle]);

  const style = item.demoCoverStyle;
  const bg = style?.baseHex ?? '#1F4E8C';
  const accent = style?.accentHex ?? '#F4C26B';
  const ink = style?.inkHex ?? '#FFFFFF';
  const padding = width >= 58 ? 8 : 5;
  const glyphSize = width >= 44 ? 14 : 11;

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
        padding: src ? 0 : padding,
      }}
    >
      {src ? (
        <img src={src} alt="" />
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
