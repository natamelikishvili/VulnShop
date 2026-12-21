using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.EntityFrameworkCore;
using VulnShop.Data;
using VulnShop.Models;

namespace VulnShop.Pages.Account
{
    public class RegisterModel : PageModel
    {
        private readonly AppDbContext _db;
        public RegisterModel(AppDbContext db) => _db = db;

        [BindProperty] public string Username { get; set; } = string.Empty;
        [BindProperty] public string Password { get; set; } = string.Empty;
        public string? Error { get; set; }

        public void OnGet()
        {
        }
        public async Task<IActionResult> OnPostAsync()
        {
            if (string.IsNullOrWhiteSpace(Username) || Password.Length < 8)
            {
                Error = "Username is required and the password must be at least 8 characters.";
                return Page();
            }

            if (await _db.Users.AnyAsync(u => u.Username == Username))
            {
                Error = "That username is already taken.";
                return Page();
            }

            var user = new User { Username = Username };
            user.PasswordHash = new PasswordHasher<User>().HashPassword(user, Password);
            _db.Users.Add(user);
            await _db.SaveChangesAsync();

            return RedirectToPage("Login");
        }
    }
}
