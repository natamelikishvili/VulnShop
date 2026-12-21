using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.EntityFrameworkCore;
using VulnShop.Data;
using VulnShop.Models;

namespace VulnShop.Pages
{
    public class SearchModel : PageModel
    {
        private readonly AppDbContext _db;
        public SearchModel(AppDbContext db) => _db = db;

        [BindProperty(SupportsGet = true)]
        public string? Q { get; set; }

        public List<Product> Results { get; set; } = new();
        public string? ExecutedQuery { get; set; }
        public string? SqlError { get; set; }
        public void OnGet()
        {
            if (string.IsNullOrWhiteSpace(Q)) return;

            // user input is concatenated into the SQL string.
            var sql = "SELECT * FROM Products WHERE Name LIKE '%" + Q + "%'";
            ExecutedQuery = sql;

            try
            {
                Results = _db.Products.FromSqlRaw(sql).ToList();
            }
            catch (Exception ex)
            {
                // leaks database error details to the user.
                SqlError = ex.Message;
            }
        }
    }
}
