
const sql = require('msnodesqlv8');

const connectionString =
  'Driver={ODBC Driver 17 for SQL Server};' +
  'Server=localhost\\SQLEXPRESS;' +
  'Database=AIFreelanceDB;' +
  'Trusted_Connection=Yes;';

console.log('Testing direct ODBC connection...');

sql.open(connectionString, (err, connection) => {
  if (err) {
    console.log('ODBC CONNECTION FAILED');
    console.dir(err, { depth: 10 });
    return;
  }

  console.log('ODBC CONNECTION SUCCESSFUL!');

  connection.query(
    'SELECT @@SERVERNAME AS ServerName, DB_NAME() AS DatabaseName',
    (error, results) => {
      if (error) console.dir(error, { depth: 10 });
      else console.log(results);

      connection.close();
    }
  );
});
