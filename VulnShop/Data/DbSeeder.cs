using Microsoft.AspNetCore.Identity;
using VulnShop.Models;

namespace VulnShop.Data
{
    public class DbSeeder
    {
        public static void Seed(AppDbContext db)
        {
            if (!db.Users.Any())
            {
                var hasher = new PasswordHasher<User>();

                var admin = new User { Username = "admin" };
                admin.PasswordHash = hasher.HashPassword(admin, "Admin123!");

                var alice = new User { Username = "alice" };
                alice.PasswordHash = hasher.HashPassword(alice, "Password1!");

                var bob = new User { Username = "bob" };
                bob.PasswordHash = hasher.HashPassword(bob, "Password1!");

                db.Users.AddRange(admin, alice, bob);
            }

            if (!db.Products.Any())
            {
                db.Products.AddRange(
                    new Product { Name = "Laptop", Description = "15 inch work laptop", Price = 899.99m },
                    new Product { Name = "Keyboard", Description = "Mechanical keyboard", Price = 79.50m },
                    new Product { Name = "Mouse", Description = "Wireless ergonomic mouse", Price = 34.90m },
                    new Product { Name = "Monitor", Description = "27 inch 4K display", Price = 329.00m },
                    new Product { Name = "Headset", Description = "Noise cancelling headset", Price = 149.00m }
                );
            }

            db.SaveChanges();
        }
    }
}
