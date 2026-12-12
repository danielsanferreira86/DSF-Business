import { useEffect, useState, lazy, Suspense } from 'react'
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom'
import { LoginPage } from './features/auth/LoginPage'
import type { Theme } from './components/ThemeToggle'

const DemoRoutes = import.meta.env.DEV ? lazy(() => import('./layouts/DemoRoutes')) : null
const THEME_KEY = 'dsf-business.theme'
function getInitialTheme(): Theme {
    try {
        const saved = localStorage.getItem(THEME_KEY)
        if (saved === 'light' || saved === 'dark') return saved
    } catch { /* Storage unavailable. */ }
    return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'
}
function App() {
    const [theme, setTheme] = useState<Theme>(getInitialTheme)
    useEffect(() => {
        document.documentElement.dataset.theme = theme
        try { localStorage.setItem(THEME_KEY, theme) } catch { /* Keep current theme. */ }
    }, [theme])
    function toggleTheme() { setTheme(current => current === 'light' ? 'dark' : 'light') }
    return <BrowserRouter><Routes><Route path="/" element={<LoginPage theme={theme} onToggleTheme={toggleTheme}/>}/>{DemoRoutes && <Route path="/demo/*" element={<Suspense fallback={<p>Carregando...</p>}><DemoRoutes theme={theme} onToggleTheme={toggleTheme}/></Suspense>}/>}<Route path="*" element={<Navigate to="/" replace/>}/></Routes></BrowserRouter>
}
export default App