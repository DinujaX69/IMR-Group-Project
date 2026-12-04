
const sql = require('mssql/msnodesqlv8');
const config = require('./server/config');

async function testDatabase() {
  try {
    console.log('Connecting to SQL Server...');

    const pool = await new sql.ConnectionPool(config.db).connect();

    console.log('DATABASE CONNECTED SUCCESSFULLY!');

    const result = await pool.request().query(
      'SELECT @@SERVERNAME AS ServerName, DB_NAME() AS DatabaseName'
    );

    console.log(result.recordset);

    await pool.close();
  } catch (error) {
    console.log('DATABASE CONNECTION FAILED');
    console.dir(error, { depth: 10 });
    console.dir(error.originalError, { depth: 10 });
  }
}

testDatabase();
