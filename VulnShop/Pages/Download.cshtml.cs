using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace VulnShop.Pages
{
    public class DownloadModel : PageModel
    {
        private readonly IWebHostEnvironment _env;
        public DownloadModel(IWebHostEnvironment env) => _env = env;

        [BindProperty(SupportsGet = true)]
        public string? FileName { get; set; }

        public List<string> AvailableFiles { get; set; } = new();

        public IActionResult OnGet()
        {
            var folder = Path.Combine(_env.ContentRootPath, "Files");

            if (string.IsNullOrWhiteSpace(FileName))
            {
                AvailableFiles = Directory.GetFiles(folder)
                    .Select(f => Path.GetFileName(f)!)
                    .ToList();
                return Page();
            }

            //no validation, so "../" can escape the Files folder.
            var path = Path.Combine(folder, FileName);

            if (!System.IO.File.Exists(path)) return NotFound("File not found.");

            return PhysicalFile(path, "text/plain");
        }
    }
}
