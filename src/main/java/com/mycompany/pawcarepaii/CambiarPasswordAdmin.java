/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/Classes/Class.java to edit this template
 */
package com.mycompany.pawcarepaii;

/**
 *
 * @author User
 */


import java.sql.Connection;
import java.sql.PreparedStatement;
import org.mindrot.jbcrypt.BCrypt;

public class CambiarPasswordAdmin {

    public static void main(String[] args) {

        String correo = "admin@pawcare.com";
        String nuevaPassword = "PawCare2026Admi";

        try {
            String hash = BCrypt.hashpw(
                    nuevaPassword,
                    BCrypt.gensalt(12)
            );

          String sql = "UPDATE dbo.Usuarios SET PasswordHash = ? WHERE Correo = ?";

            try (Connection cn = ConexionDB.getConexion();
                 PreparedStatement ps = cn.prepareStatement(sql)) {

                ps.setString(1, hash);
                ps.setString(2, correo);

                int filas = ps.executeUpdate();

                if (filas > 0) {
                    System.out.println("CONTRASEÑA ACTUALIZADA CORRECTAMENTE");
                } else {
                    System.out.println("NO SE ENCONTRO EL USUARIO");
                }
            }

        } catch (Exception e) {
            System.out.println("ERROR: " + e.getMessage());
            e.printStackTrace();
        }
    }

    
}
