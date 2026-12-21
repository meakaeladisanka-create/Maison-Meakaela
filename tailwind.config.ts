import type { Config } from 'tailwindcss';
// Solenne design tokens: one source of truth for the whole estate.
const config: Config = {
  content: ['./app/**/*.{ts,tsx}', './components/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        emerald: { DEFAULT: '#244B37', deep: '#244B37' },
        ivory: { DEFAULT: '#FAF6EB' },
        gold: { DEFAULT: '#AF9256' },
        sage: { DEFAULT: '#A4B19C' },
        espresso: { DEFAULT: '#49342B' },
      },
      fontFamily: {
        serif: ['"Cormorant Garamond"', 'Georgia', 'serif'],
        sans: ['"Source Sans 3"', 'system-ui', 'sans-serif'],
      },
      boxShadow: { pearl: '0 1px 0 rgba(175,146,86,.35), 0 8px 24px -12px rgba(73,52,43,.25)' },
    },
  },
  plugins: [],
};
export default config;
