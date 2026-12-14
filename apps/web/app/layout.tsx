import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "Research Agent", description: "Evidence-led AI research in Mongolian and English." };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="mn"><body>{children}</body></html>; }
