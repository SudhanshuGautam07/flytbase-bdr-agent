import type { Metadata } from 'next';
import './styles.css';
// The connected database is in Frankfurt; keep server functions close to it.
export const preferredRegion = 'fra1';
export const metadata: Metadata={title:'Nexora — Your business, in one place',description:'A thoughtful workspace for membership businesses.'};
export default function RootLayout({children}:{children:React.ReactNode}) {return <html lang="en"><body>{children}</body></html>}
