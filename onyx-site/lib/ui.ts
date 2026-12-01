export const buttonBase =
  "inline-flex select-none items-center justify-center gap-2 rounded-md text-[15px] font-medium transition-colors duration-200 disabled:cursor-not-allowed disabled:opacity-60";

export const buttonPrimary = `${buttonBase} h-11 bg-ink px-5 text-white hover:bg-black active:bg-black`;

export const buttonSecondary = `${buttonBase} h-11 border border-line bg-white px-5 text-ink hover:border-line-strong hover:bg-paper-2`;

export const buttonNav = `${buttonBase} h-9 bg-ink px-4 text-[13.5px] text-white hover:bg-black`;

export const fieldLabel =
  "block font-mono text-[10.5px] uppercase tracking-[0.16em] text-ink-2";

export const fieldInput =
  "h-11 w-full rounded-md border border-line bg-white px-3.5 text-[15.5px] text-ink placeholder:text-[#b4b4b0] transition-[border-color,box-shadow] duration-200 focus:border-line-strong focus:outline-none focus:ring-4 focus:ring-ink/[0.05] aria-[invalid=true]:border-[#c4553f]";
