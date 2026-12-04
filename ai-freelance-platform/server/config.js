module.exports = {
  port: process.env.PORT || 3000,
  db: {
    connectionString:
      'Driver={ODBC Driver 17 for SQL Server};' +
      'Server=localhost\\SQLEXPRESS;' +
      'Database=AIFreelanceDB;' +
      'Trusted_Connection=Yes;'
  }
};