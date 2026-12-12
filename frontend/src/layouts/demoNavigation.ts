import { House, Folder, ShoppingBag, ShoppingCart, Wallet, ChartColumn, Settings } from 'lucide-react'

export const items = [
    { path: '/demo', label: 'Início', icon: House },
    { path: '/demo/cadastros', label: 'Cadastros', icon: Folder },
    { path: '/demo/compras', label: 'Compras', icon: ShoppingBag },
    { path: '/demo/vendas', label: 'Vendas', icon: ShoppingCart },
    { path: '/demo/financeiro', label: 'Financeiro', icon: Wallet },
    { path: '/demo/relatorios', label: 'Relatórios', icon: ChartColumn },
    { path: '/demo/configuracoes', label: 'Configurações', icon: Settings },
]

export const demoModules = items.slice(1)