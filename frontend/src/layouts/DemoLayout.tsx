import { useState } from 'react'
import { Box, Menu, Folder, ShoppingBag, ShoppingCart, Wallet, ChartColumn, Inbox, ArrowLeft } from 'lucide-react'
import { NavLink, Link, Outlet } from 'react-router-dom'
import { ThemeToggle } from '../components/ThemeToggle'
import type { Theme } from '../components/ThemeToggle'
import '../styles/layout.css'

import { items, demoModules } from './demoNavigation'

export function DemoLayout({ theme, onToggleTheme }: { theme: Theme; onToggleTheme: () => void }) {
    const [collapsed, setCollapsed] = useState(false)
    return (
        <div className="dsf-shell">
            <header className="dsf-header">
                <button type="button" className="icon-button" aria-label="Alternar menu" aria-expanded={!collapsed} aria-controls="dsf-nav" onClick={() => setCollapsed(v => !v)}><Menu size={20}/></button>
                <div className="login-brand"><Box size={22}/> DSF-Business</div>
                <div className="dsf-header-actions"><ThemeToggle theme={theme} onToggle={onToggleTheme}/><Link className="icon-button" to="/" title="Voltar ao login" aria-label="Voltar ao login"><ArrowLeft size={18}/></Link></div>
            </header>
            <div className={`dsf-body ${collapsed ? 'is-collapsed' : ''}`}>
                <nav id="dsf-nav" className="dsf-nav" aria-label="Menu principal">
                    {items.map(({ path, label, icon: Icon }) => <NavLink key={path} to={path} end={path === '/demo'} title={label} aria-label={label}><Icon size={20}/><span>{label}</span></NavLink>)}
                </nav>
                <main className="dsf-content"><div className="dsf-notice">Demonstração local - sem autenticação ou dados reais.</div><Outlet/></main>
            </div>
            <footer className="login-footer">DSF-Business · Projeto de estudos · Daniel S. Ferreira</footer>
        </div>
    )
}

export function DashboardPage() {
    return <section className="dsf-section"><h1>Visão geral</h1><p className="dsf-muted">Bem-vindo ao DSF-Business.</p><div className="dsf-panel">Unidade de negócio: não configurada</div><div className="dsf-metrics">{[{label:'Vendas',icon:ShoppingCart},{label:'Compras',icon:ShoppingBag},{label:'Despesas',icon:Wallet},{label:'Saldo',icon:ChartColumn}].map(({label,icon:Icon}) => <article className="dsf-panel" key={label}><div className="dsf-metric-label">{label}<Icon size={18}/></div><strong>—</strong><small>Sem dados integrados</small></article>)}</div><div className="dsf-panel"><h2>Movimentações recentes</h2><div className="dsf-empty"><Inbox size={32}/><p>Nenhuma movimentação disponível.</p></div></div><h2>Acesso rápido</h2><div className="dsf-metrics">{demoModules.slice(0,4).map(({path,label,icon:Icon}) => <Link className="dsf-panel dsf-quick" key={path} to={path}><Icon size={20}/>{label}</Link>)}</div></section>
}

export function ModulePage({ title }: { title: string }) {
    return <section className="dsf-section"><h1>{title}</h1><div className="dsf-panel dsf-empty"><Folder size={32}/><h2>Módulo em desenvolvimento</h2><p>As funcionalidades serão disponibilizadas progressivamente.</p></div></section>
}