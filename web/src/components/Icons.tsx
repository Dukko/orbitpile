import React from 'react';

interface IconProps {
  size?: number;
  className?: string;
}

const base = (size: number) => ({
  width: size,
  height: size,
  viewBox: '0 0 24 24',
  fill: 'none',
  stroke: 'currentColor',
  strokeWidth: 2,
  strokeLinecap: 'round' as const,
  strokeLinejoin: 'round' as const,
  'aria-hidden': true,
});

export const BooksIcon: React.FC<IconProps> = ({ size = 22, className }) => (
  <svg {...base(size)} className={className}>
    <path d="M4 19.5V4.5A1.5 1.5 0 0 1 5.5 3H9v18H5.5A1.5 1.5 0 0 1 4 19.5Z" />
    <path d="M12 4.5A1.5 1.5 0 0 1 13.5 3H16v18h-2.5A1.5 1.5 0 0 1 12 19.5V4.5Z" />
    <path d="m18.5 4.2 2.2 15.8" />
  </svg>
);

export const FilmIcon: React.FC<IconProps> = ({ size = 22, className }) => (
  <svg {...base(size)} className={className}>
    <rect x="3" y="4" width="18" height="16" rx="2" />
    <path d="M7 4v16M17 4v16M3 9h4M17 9h4M3 15h4M17 15h4" />
  </svg>
);

export const GamepadIcon: React.FC<IconProps> = ({ size = 22, className }) => (
  <svg {...base(size)} className={className}>
    <path d="M6 12h4M8 10v4" />
    <circle cx="15" cy="13" r="0.9" fill="currentColor" stroke="none" />
    <circle cx="17.5" cy="11" r="0.9" fill="currentColor" stroke="none" />
    <path d="M7 7h10a4.5 4.5 0 0 1 4.4 5.4l-.8 3.6a2.6 2.6 0 0 1-4.5 1.1L14.5 15h-5l-1.6 2.1a2.6 2.6 0 0 1-4.5-1.1l-.8-3.6A4.5 4.5 0 0 1 7 7Z" />
  </svg>
);

export const PlusIcon: React.FC<IconProps> = ({ size = 18, className }) => (
  <svg {...base(size)} className={className}>
    <path d="M12 5v14M5 12h14" />
  </svg>
);

export const SealCheckIcon: React.FC<IconProps> = ({ size = 22, className }) => (
  <svg {...base(size)} className={className}>
    <path d="M12 2.5 14.7 5l3.6-.3.9 3.5L22 10.5l-1.8 3.2.5 3.6-3.4 1.2L15.6 21 12 20l-3.6 1-1.7-2.5-3.4-1.2.5-3.6L2 10.5l2.8-2.3.9-3.5 3.6.3Z" />
    <path d="m9 12 2 2 4-4" />
  </svg>
);

export const SlidersIcon: React.FC<IconProps> = ({ size = 22, className }) => (
  <svg {...base(size)} className={className}>
    <path d="M4 6h16M4 12h16M4 18h16" />
    <circle cx="9" cy="6" r="2" fill="currentColor" />
    <circle cx="15" cy="12" r="2" fill="currentColor" />
    <circle cx="10" cy="18" r="2" fill="currentColor" />
  </svg>
);

export const ArrowRightIcon: React.FC<IconProps> = ({ size = 18 }) => (
  <svg {...base(size)}>
    <path d="M5 12h14M13 6l6 6-6 6" />
  </svg>
);

export const ArrowLeftIcon: React.FC<IconProps> = ({ size = 18 }) => (
  <svg {...base(size)}>
    <path d="M19 12H5M11 6l-6 6 6 6" />
  </svg>
);

export const PlayIcon: React.FC<IconProps> = ({ size = 16 }) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
    <path d="M6 4.5v15l13-7.5Z" />
  </svg>
);

export const BookIcon: React.FC<IconProps> = ({ size = 14 }) => (
  <svg {...base(size)}>
    <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V4H6.5A2.5 2.5 0 0 0 4 6.5Z" />
    <path d="M4 19.5V21h16" />
  </svg>
);

export const HeadphonesIcon: React.FC<IconProps> = ({ size = 14 }) => (
  <svg {...base(size)}>
    <path d="M3 18v-6a9 9 0 0 1 18 0v6" />
    <path d="M21 19a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h3ZM3 19a2 2 0 0 0 2 2h1a2 2 0 0 0 2-2v-3a2 2 0 0 0-2-2H3Z" />
  </svg>
);

export const SearchIcon: React.FC<IconProps> = ({ size = 18, className }) => (
  <svg {...base(size)} className={className}>
    <circle cx="11" cy="11" r="7" />
    <path d="m20 20-3.5-3.5" />
  </svg>
);

export const HelpCircleIcon: React.FC<IconProps> = ({ size = 18 }) => (
  <svg {...base(size)}>
    <circle cx="12" cy="12" r="9" />
    <path d="M9.5 9a2.5 2.5 0 1 1 3.7 2.2c-.8.5-1.2 1-1.2 2" />
    <circle cx="12" cy="16.8" r="0.8" fill="currentColor" stroke="none" />
  </svg>
);

export const ChevronIcon: React.FC<{ direction: 'up' | 'down' | 'right'; size?: number }> = ({ direction, size = 16 }) => {
  const path = direction === 'up' ? 'm6 15 6-6 6 6' : direction === 'down' ? 'm6 9 6 6 6-6' : 'm9 6 6 6-6 6';
  return (
    <svg {...base(size)}>
      <path d={path} />
    </svg>
  );
};

export const LeafIcon: React.FC<IconProps> = ({ size = 15 }) => (
  <svg {...base(size)}>
    <path d="M11 20A7 7 0 0 1 9.8 6.1C15.5 5 17 4.48 19 2c1 2 2 4.18 2 8 0 5.5-4.78 10-10 10Z" />
    <path d="M2 21c0-3 1.85-5.36 5.08-6C9.5 14.52 12 13 13 12" />
  </svg>
);

export const AlertIcon: React.FC<IconProps> = ({ size = 18 }) => (
  <svg {...base(size)}>
    <path d="m12 3 9.5 17H2.5Z" />
    <path d="M12 10v4" />
    <circle cx="12" cy="17" r="0.8" fill="currentColor" stroke="none" />
  </svg>
);

export const StarRating: React.FC<{ stars: number; size?: number }> = ({ stars, size = 16 }) => (
  <span className="stars-row" role="img" aria-label={`${stars} out of 5 stars`}>
    {[1, 2, 3, 4, 5].map((pos) => {
      const full = stars >= pos;
      const half = !full && stars >= pos - 0.5;
      const clipId = `half-star-${pos}-${Math.round(stars * 10)}`;
      return (
        <svg key={pos} width={size} height={size} viewBox="0 0 24 24" aria-hidden="true">
          {half && (
            <defs>
              <clipPath id={clipId}>
                <rect x="0" y="0" width="12" height="24" />
              </clipPath>
            </defs>
          )}
          <path
            d="m12 2.5 2.9 6.1 6.6.8-4.9 4.6 1.3 6.5L12 17.3 6.1 20.5l1.3-6.5-4.9-4.6 6.6-.8Z"
            fill={full ? 'currentColor' : 'none'}
            stroke="currentColor"
            strokeWidth="1.8"
            strokeLinejoin="round"
            opacity={full ? 1 : 0.45}
          />
          {half && (
            <path
              d="m12 2.5 2.9 6.1 6.6.8-4.9 4.6 1.3 6.5L12 17.3 6.1 20.5l1.3-6.5-4.9-4.6 6.6-.8Z"
              fill="currentColor"
              clipPath={`url(#${clipId})`}
            />
          )}
        </svg>
      );
    })}
  </span>
);
