\# VulnShop: a vulnerable web app protected by a WAF



I built a small web application with deliberate security holes, put a Web Application Firewall in front of it, and tested how well the WAF detects and blocks attacks.



> \*\*Warning:\*\* the application is intentionally insecure. Run it only on your own computer for testing.



\## What is in it



\- \*\*VulnShop\*\*: an ASP.NET Core 8 (Razor Pages) shop with login, product search, a feedback form, a file download page and a SQLite database.

\- \*\*WAF\*\*: nginx with ModSecurity and the OWASP Core Rule Set, running as a reverse proxy in Docker.

\- \*\*Evidence\*\*: exported WAF logs for each test stage.



The application container has no public port. The only way in is through the WAF on port 8080.



\## What you need



\- Docker Desktop (with Docker Compose)

\- Git



You do not need Visual Studio, the .NET SDK or SQLite. The app is built inside Docker.



\## Run it



```

git clone https://github.com/natamelikishvili/VulnShop

cd VulnShop

docker compose up --build

```



The first build takes a few minutes. Then open \*\*http://localhost:8080\*\*.



On first start the app creates its own database with three demo users and five products.



Demo accounts:



\- `admin` / `Admin123!`

\- `alice` / `Password1!`

\- `bob` / `Password1!`



\## Check that it works



\- Log in, search for `lap`, send a feedback message, and open the Downloads page.

\- Run `docker compose ps`. The WAF shows a published port and the app shows none.

\- Open http://localhost:5000. It should fail, because the app cannot be reached directly.



\## Stop and reset



Run `docker compose down`. The database lives inside the app container, so this also resets the data (new users and feedback are removed).



\## Detection mode and blocking mode



The mode is set in `docker-compose.yml`, in the `waf` service:



\- `MODSEC\_RULE\_ENGINE: On` blocks attacks with a 403 page. This is the delivered setting.

\- `MODSEC\_RULE\_ENGINE: DetectionOnly` only logs attacks and lets them through.



After changing it, run `docker compose down` and then `docker compose up -d`.



`PARANOIA: 1` sets how strict the rules are.



\## Try some attacks



These payloads are what I used in my tests. Log in first, because Feedback needs it. In blocking mode, the attacks should return a 403 page.



\- SQL injection, in Search: `' OR 1=1--`

\- SQL injection that reads other data, in Search: `x' UNION SELECT Id, Username, PasswordHash, '0' FROM Users--`

\- Reflected XSS, in Search: `<script>alert(1)</script>`

\- Stored XSS, in the Feedback message: `<script>alert(1)</script>`

\- Path traversal: `http://localhost:8080/Download?fileName=../../etc/passwd`



A single apostrophe (`'`) is not flagged at paranoia level 1, so the app shows a SQL error. This is one of the gaps I describe in the report.



If you test the path traversal URLs in a browser you have already used for them, open a private window, because the browser may show a cached copy that never reaches the WAF.



\## Logs



\- Live logs: `docker compose logs waf` and `docker compose logs app`.

\- To save a stage as files, run this from the project folder:



```

powershell -ExecutionPolicy Bypass -File .\\tools\\Export-WafLogs.ps1 -Phase my-test-name

```



It writes the logs and a summary table to `evidence\\my-test-name`, with session cookies replaced by `\[REDACTED]`. Restart the containers (`docker compose down`, then `up -d`) before each stage, so each export only contains that stage.



\## Optional: run the app without the WAF



I used this for the baseline tests. From the `VulnShop` folder (the one with the Dockerfile):



```

docker build -t vulnshop-app .

docker run --rm -p 5000:8080 vulnshop-app

```



The app is then at http://localhost:5000. Stop it with Ctrl+C before using the Compose setup.



\## Project layout



\- `docker-compose.yml`: the app container and the WAF container

\- `VulnShop/`: the application (Dockerfile, Pages, Data, Models, Migrations, Files)

\- `tools/Export-WafLogs.ps1`: exports the WAF logs and a summary table

\- `evidence/`: exported logs for each test stage (detection, blocking, abnormal requests, legitimate traffic, false positives)



\## The deliberate vulnerabilities



\- SQL injection in Search (the search text is added to the SQL query)

\- Reflected XSS in Search, and stored XSS in Feedback (output is not encoded)

\- Path traversal in Download (the file name is not checked)

\- The search page shows raw SQL errors



The full write-up of the tests, findings and recommendations is in my report.

