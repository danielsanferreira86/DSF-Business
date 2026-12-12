import { Routes, Route, Navigate } from 'react-router-dom'
import { DemoLayout, DashboardPage, ModulePage } from './DemoLayout'
import { demoModules } from './demoNavigation'
import type { Theme } from '../components/ThemeToggle'
export default function DemoRoutes(props: { theme: Theme; onToggleTheme: () => void }) {
    return <Routes><Route element={<DemoLayout {...props}/>}><Route index element={<DashboardPage/>}/>{demoModules.map(m => <Route key={m.path} path={m.path.replace('/demo/', '')} element={<ModulePage title={m.label}/>}/>)}<Route path="*" element={<Navigate to="/demo" replace/>}/></Route></Routes>
}