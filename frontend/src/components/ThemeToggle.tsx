import { Moon, Sun } from 'lucide-react'

export type Theme = 'light' | 'dark'

interface ThemeToggleProps {
    theme: Theme
    onToggle: () => void
}

export function ThemeToggle({
    theme,
    onToggle,
}: ThemeToggleProps) {
    const isDark = theme === 'dark'

    const label = isDark
        ? 'Ativar tema claro'
        : 'Ativar tema escuro'

    return (
        <button
            type="button"
            className="icon-button"
            onClick={onToggle}
            aria-label={label}
            title={label}
        >
            {isDark ? (
                <Sun size={18} aria-hidden="true" />
            ) : (
                <Moon size={18} aria-hidden="true" />
            )}

            <span>{isDark ? 'Claro' : 'Escuro'}</span>
        </button>
    )
}
