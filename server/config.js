// Database connection settings. Edit these values OR set the environment variables.
module.exports = {
  port: process.env.PORT || 3000,
  db: {
    server: process.env.DB_SERVER || 'localhost',
    port: Number(process.env.DB_PORT || 1433),
    user: process.env.DB_USER || 'sa',
    password: process.env.DB_PASSWORD || 'YourStrong@Passw0rd',   // <-- change to your SQL Server password
    database: 'AIFreelanceDB',
    options: { encrypt: false, trustServerCertificate: true },
  },
};
