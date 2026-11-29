/*
 * Click nbfs://nbhost/SystemFileSystem/Templates/Licenses/license-default.txt to change this license
 * Click nbfs://nbhost/SystemFileSystem/Templates/JSP_Servlet/Servlet.java to edit this template
 */
package com.mycompany.pawcarepaii;


import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Locale;

import org.mindrot.jbcrypt.BCrypt;
/**
 *
 * @author susyo
 */

@WebServlet("/LoginServlet")
public class LoginServlet extends HttpServlet {

    @Override
    protected void doPost(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String correo = request.getParameter("correo");
        String password = request.getParameter("password");

        if (correo == null || password == null ||
            correo.isBlank() || password.isBlank()) {

            mostrarError(request, response);
            return;
        }

        correo = correo.trim().toLowerCase(Locale.ROOT);

        String sql = "SELECT IdUsuario, NombreCompleto, "
                + "PasswordHash, Rol "
                + "FROM Usuarios "
                + "WHERE Correo = ? AND Estado = 1";

        try (Connection cn = ConexionDB.getConexion();
             PreparedStatement ps = cn.prepareStatement(sql)) {

            ps.setString(1, correo);

            try (ResultSet rs = ps.executeQuery()) {

                if (rs.next() &&
                    BCrypt.checkpw(
                        password,
                        rs.getString("PasswordHash"))) {

                    // Crear una nueva sesión autenticada
                    HttpSession anterior =
                            request.getSession(false);

                    if (anterior != null) {
                        anterior.invalidate();
                    }

                    HttpSession sesion =
                            request.getSession(true);

                    sesion.setAttribute(
                            "idUsuario",
                            rs.getInt("IdUsuario"));

                    sesion.setAttribute(
                            "nombreUsuario",
                            rs.getString("NombreCompleto"));

                    sesion.setAttribute(
                            "rol",
                            rs.getString("Rol"));

                    sesion.setMaxInactiveInterval(30 * 60);

                    response.sendRedirect(
                            request.getContextPath()
                            + "/index.jsp");

                    return;
                }
            }

            mostrarError(request, response);

        } catch (SQLException | IllegalArgumentException e) {

            getServletContext().log(
                    "Error al iniciar sesión", e);

            request.setAttribute(
                    "error",
                    "No se pudo iniciar sesión. "
                    + "Intenta nuevamente.");

            request.getRequestDispatcher("/login.jsp")
                    .forward(request, response);
        }
    }

    private void mostrarError(
            HttpServletRequest request,
            HttpServletResponse response)
            throws ServletException, IOException {

        request.setAttribute(
                "error",
                "Correo o contraseña incorrectos.");

        request.getRequestDispatcher("/login.jsp")
                .forward(request, response);
    }
}
