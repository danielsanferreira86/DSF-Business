using Xunit;
public class CatalogTests
{
    static string Root(){var d=new DirectoryInfo(AppContext.BaseDirectory);while(d!=null){var p=Path.Combine(d.FullName,"database");if(File.Exists(Path.Combine(p,"manifest.json")))return p;d=d.Parent;}throw new DirectoryNotFoundException();}
    [Theory][InlineData("sqlserver")][InlineData("postgresql")]
    public void ValidCatalog(string provider){var m=Catalog.Load(Root(),provider);Assert.Equal("MI00001",m[0].Code);}
    [Theory][InlineData("oracle")][InlineData("SQLSERVER")]
    public void RejectProvider(string provider)=>Assert.Throws<InvalidDataException>(()=>Catalog.Load(Root(),provider));
    [Theory][InlineData("sqlserver")][InlineData("postgresql")]
    public void RejectChangedBytes(string provider){var root=Path.Combine(Path.GetTempPath(),Guid.NewGuid().ToString());Directory.CreateDirectory(root);try{File.Copy(Path.Combine(Root(),"manifest.json"),Path.Combine(root,"manifest.json"));foreach(var p in new[]{"sqlserver","postgresql"}){var rel=$"{p}/migrations/MI00001.sql";Directory.CreateDirectory(Path.Combine(root,p,"migrations"));File.Copy(Path.Combine(Root(),rel),Path.Combine(root,rel));}File.AppendAllText(Path.Combine(root,provider,"migrations/MI00001.sql"),"-- changed");Assert.Throws<InvalidDataException>(()=>Catalog.Load(root,provider));}finally{Directory.Delete(root,true);}}
}
