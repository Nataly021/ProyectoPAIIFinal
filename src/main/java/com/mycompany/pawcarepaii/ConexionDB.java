
package com.mycompany.pawcarepaii;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class ConexionDB {

    private static final String URL =
            "jdbc:sqlserver://Nataly:1433;"
            + "databaseName=PawCareDB;"
            + "encrypt=true;"
            + "trustServerCertificate=true;";

    private static final String USER = "sa";
    private static final String PASSWORD = "Avanzada";

    private ConexionDB() {
    }

    public static Connection getConexion() throws SQLException {

        try {
            Class.forName(
                "com.microsoft.sqlserver.jdbc.SQLServerDriver"
            );
        } catch (ClassNotFoundException e) {
            throw new SQLException("Driver no encontrado", e);
        }

        Connection cn = DriverManager.getConnection(
                URL, USER, PASSWORD);

        System.out.println("PAWCARE CONECTADO A: "
                + cn.getCatalog());

        return cn;
    }
}
