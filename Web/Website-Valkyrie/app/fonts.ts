import localFont from "next/font/local";

// woff2 (about 60% smaller than the TTF originals). The Thin cut is not
// listed: nothing on the site sets a weight below 400.

export const lineSeedSans = localFont({
  src: [
    {
      path: "../public/fonts/LINESeedSansTH_Rg.woff2",
      weight: "400",
      style: "normal",
    },
    {
      path: "../public/fonts/LINESeedSansTH_Bd.woff2",
      weight: "700",
      style: "normal",
    },
    {
      path: "../public/fonts/LINESeedSansTH_XBd.woff2",
      weight: "800",
      style: "normal",
    },
    {
      path: "../public/fonts/LINESeedSansTH_He.woff2",
      weight: "900",
      style: "normal",
    },
  ],
  variable: "--font-line-seed",
  display: "swap",
});
