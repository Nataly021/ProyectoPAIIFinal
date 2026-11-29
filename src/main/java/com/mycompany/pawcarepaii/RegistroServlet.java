/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/JSP_Servlet/Servlet.java to edit this template
 */
package com.mycompany.pawcarepaii;

import java.io.IOException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.nio.charset.StandardCharsets;
import java.util.Locale;

import org.mindrot.jbcrypt.BCrypt;
/**
 *
 * @author susyo
 */

@WebServlet("/RegistroServlet")
public class RegistroServlet extends HttpServlet {

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String nombre = request.getParameter("nombre");
        String correo = request.getParameter("correo");
        String password = request.getParameter("password");
        String confirmar = request.getParameter("confirmarPassword");

        // Validar campos obligatorios
        if (nombre == null || correo == null ||
            password == null || confirmar == null ||
            nombre.isBlank() || correo.isBlank()) {

            mostrarError(request, response,
                    "Debes completar todos los campos.");
            return;
        }

        nombre = nombre.trim();
        correo = correo.trim().toLowerCase(Locale.ROOT);

        if (nombre.length() > 100 ||
            correo.length() > 150 ||
            !correo.matches("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")) {

            mostrarError(request, response,
                    "Nombre o correo electrónico inválido.");
            return;
        }

        // Verificar contraseñas
        if (!password.equals(confirmar)) {
            mostrarError(request, response,
                    "Las contraseñas no coinciden.");
            return;
        }

        int bytes = password.getBytes(
                StandardCharsets.UTF_8).length;

        if (password.length() < 12 || bytes > 72) {
            mostrarError(request, response,
                    "La contraseña debe tener al menos "
                    + "12 caracteres y no superar 72 bytes.");
            return;
        }

        // Proteger contraseña
        String hash = BCrypt.hashpw(
                password, BCrypt.gensalt(12));

        String sql = "INSERT INTO Usuarios "
                + "(NombreCompleto, Correo, PasswordHash, Rol) "
                + "VALUES (?, ?, ?, ?)";

        try (Connection cn = ConexionDB.getConexion();
             PreparedStatement ps = cn.prepareStatement(sql)) {

            ps.setString(1, nombre);
            ps.setString(2, correo);
            ps.setString(3, hash);
            ps.setString(4, "Recepcionista");

            ps.executeUpdate();

            response.sendRedirect(
                    request.getContextPath()
                    + "/login.jsp?registro=exitoso");

      } catch (SQLException e) {

    e.printStackTrace();

    getServletContext().log(
            "ERROR AL REGISTRAR USUARIO", e);

    mostrarError(request, response,
            "Error al registrar: " + e.getMessage());

           } catch (Exception e) {

    e.printStackTrace();

    getServletContext().log(
            "ERROR GENERAL AL REGISTRAR", e);

    mostrarError(request, response,
            "Ocurrió un error al crear la cuenta.");
}
}
    private void mostrarError(
            HttpServletRequest request,
            HttpServletResponse response,
            String mensaje)
            throws ServletException, IOException {

        request.setAttribute("error", mensaje);

        request.getRequestDispatcher("/registro.jsp")
                .forward(request, response);
    }
}
