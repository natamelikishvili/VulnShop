using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.EntityFrameworkCore;
using VulnShop.Data;
using VulnShop.Models;

namespace VulnShop.Pages
{
    [Authorize]
    public class FeedbackModel : PageModel
    {
        private readonly AppDbContext _db;
        public FeedbackModel(AppDbContext db) => _db = db;

        [BindProperty] public string Name { get; set; } = string.Empty;
        [BindProperty] public string Message { get; set; } = string.Empty;
        public List<Feedback> Entries { get; set; } = new();

        public async Task OnGetAsync()
        {
            Entries = await _db.Feedbacks.OrderByDescending(f => f.CreatedAt).ToListAsync();
        }

        public async Task<IActionResult> OnPostAsync()
        {
            if (string.IsNullOrWhiteSpace(Name) || string.IsNullOrWhiteSpace(Message))
            {
                Entries = await _db.Feedbacks.OrderByDescending(f => f.CreatedAt).ToListAsync();
                return Page();
            }

            _db.Feedbacks.Add(new Feedback { Name = Name, Message = Message });
            await _db.SaveChangesAsync();
            return RedirectToPage();
        }
    }
}
