import { useState } from 'react'
import type { FormEvent } from 'react'

import {
    Box,
    User,
    LockKeyhole,
    Eye,
    EyeOff,
    LogIn,
} from 'lucide-react'

import { ThemeToggle } from '../../components/ThemeToggle'
import type { Theme } from '../../components/ThemeToggle'

interface LoginPageProps {
    theme: Theme
    onToggleTheme: () => void
}

export function LoginPage({
    theme,
    onToggleTheme,
}: LoginPageProps) {
    const [username, setUsername] = useState('')
    const [password, setPassword] = useState('')
    const [showPassword, setShowPassword] = useState(false)
    const [message, setMessage] = useState('')

    function handleSubmit(event: FormEvent<HTMLFormElement>) {
        event.preventDefault()

        setMessage(
            'A integração com o serviço de autenticação ' +
            'será disponibilizada na próxima etapa.'
        )
    }

    return (
        <main className="login-page">
            <header className="login-header">
                <div className="login-brand">
                    <Box size={22} aria-hidden="true" />
                    <span>DSF-Business</span>
                </div>

                <ThemeToggle
                    theme={theme}
                    onToggle={onToggleTheme}
                />
            </header>

            <section className="login-content">
                <div className="login-card">
                    <div className="login-heading">
                        <div className="login-symbol">
                            <Box size={34} aria-hidden="true" />
                        </div>

                        <h1>DSF-Business</h1>

                        <p>Gestão simplificada de negócios</p>
                    </div>

                    <form
                        className="login-form"
                        onSubmit={handleSubmit}
                    >
                        <div className="form-field">
                            <label htmlFor="username">
                                Usuário
                            </label>

                            <div className="input-wrapper">
                                <User
                                    size={18}
                                    aria-hidden="true"
                                />

                                <input
                                    id="username"
                                    name="username"
                                    type="text"
                                    autoComplete="username"
                                    placeholder="Informe seu usuário"
                                    value={username}
                                    onChange={(event) =>
                                        setUsername(event.target.value)
                                    }
                                    required
                                />
                            </div>
                        </div>

                        <div className="form-field">
                            <label htmlFor="password">
                                Senha
                            </label>

                            <div className="input-wrapper">
                                <LockKeyhole
                                    size={18}
                                    aria-hidden="true"
                                />

                                <input
                                    id="password"
                                    name="password"
                                    type={
                                        showPassword
                                            ? 'text'
                                            : 'password'
                                    }
                                    autoComplete="current-password"
                                    placeholder="Informe sua senha"
                                    value={password}
                                    onChange={(event) =>
                                        setPassword(event.target.value)
                                    }
                                    required
                                />

                                <button
                                    type="button"
                                    className="password-toggle"
                                    onClick={() =>
                                        setShowPassword(!showPassword)
                                    }
                                    aria-label={
                                        showPassword
                                            ? 'Ocultar senha'
                                            : 'Mostrar senha'
                                    }
                                >
                                    {showPassword ? (
                                        <EyeOff size={18} />
                                    ) : (
                                        <Eye size={18} />
                                    )}
                                </button>
                            </div>
                        </div>

                        <button
                            type="submit"
                            className="primary-button login-submit"
                        >
                            <LogIn size={18} aria-hidden="true" />
                            Entrar
                        </button>

                        {message && (
                            <div
                                className="login-message"
                                role="status"
                            >
                                {message}
                            </div>
                        )}
                    </form>

                    <div className="login-card-footer">
                        Ambiente de desenvolvimento
                    </div>
                </div>
            </section>

            <footer className="login-footer">
                <p>DSF-Business · Projeto de estudos</p>
                <p>Desenvolvido por Daniel S. Ferreira</p>
            </footer>
        </main>
    )
}
