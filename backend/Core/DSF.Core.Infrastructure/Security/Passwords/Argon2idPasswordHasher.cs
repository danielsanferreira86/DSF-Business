using DSF.Core.Application.Security.Abstractions;
using Sodium;

namespace DSF.Core.Infrastructure.Security.Passwords;

public sealed class Argon2idPasswordHasher : IPasswordHasher {
    public string HashPassword(string password) {
        ArgumentException.ThrowIfNullOrEmpty(password);

        return PasswordHash.ArgonHashString(
            password,
            PasswordHash.StrengthArgon.Interactive);
    }

    public bool VerifyPassword(
        string password,
        string passwordHash) {
        if (string.IsNullOrEmpty(password) ||
            string.IsNullOrWhiteSpace(passwordHash)) {
            return false;
        }

        if (!passwordHash.StartsWith(
                "$argon2id$",
                StringComparison.Ordinal)) {
            return false;
        }

        return PasswordHash.ArgonHashStringVerify(
            passwordHash,
            password);
    }
}
