namespace DSF.Core.Application.Security.Abstractions;

public interface IPasswordHasher
{
    string HashPassword(string password);

    bool VerifyPassword(
        string password,
        string passwordHash);
}
