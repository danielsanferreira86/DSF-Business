using Microsoft.Extensions.DependencyInjection;

namespace DSF.Business.Application.DependencyInjection;

public static class ServiceCollectionExtensions
{
    public static IServiceCollection AddBusinessApplication(
        this IServiceCollection services)
    {
        ArgumentNullException.ThrowIfNull(services);

        return services;
    }
}
