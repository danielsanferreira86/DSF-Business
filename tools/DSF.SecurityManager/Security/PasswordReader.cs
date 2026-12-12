using System.Text;

namespace DSF.SecurityManager.Security;

internal static class PasswordReader
{
    public static string Read(string prompt)
    {
        if (Console.IsInputRedirected)
        {
            throw new InvalidOperationException(
                "A leitura da senha exige um terminal interativo.");
        }

        Console.Write(prompt);

        var password = new StringBuilder();

        while (true)
        {
            var key = Console.ReadKey(intercept: true);

            if (key.Key == ConsoleKey.Enter)
            {
                Console.WriteLine();
                return password.ToString();
            }

            if (key.Key == ConsoleKey.Escape)
            {
                Console.WriteLine();

                throw new OperationCanceledException(
                    "Operacao cancelada.");
            }

            if (key.Key == ConsoleKey.Backspace)
            {
                if (password.Length > 0)
                {
                    password.Length--;
                    Console.Write("\b \b");
                }

                continue;
            }

            if (!char.IsControl(key.KeyChar))
            {
                password.Append(key.KeyChar);
                Console.Write("*");
            }
        }
    }
}
