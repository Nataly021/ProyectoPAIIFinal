package com.mycompany.pawcarepaii;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;

public final class Acceso {

    public static final String ADMIN = "Administrador";
    public static final String VETERINARIO = "Veterinario";
    public static final String RECEPCION = "Recepcionista";

    private Acceso() {
    }

    public static boolean haySesion(HttpServletRequest request) {
        HttpSession sesion = request.getSession(false);

        return sesion != null
                && sesion.getAttribute("idUsuario") != null;
    }

    public static String rol(HttpServletRequest request) {
        HttpSession sesion = request.getSession(false);

        if (sesion == null || sesion.getAttribute("rol") == null) {
            return "";
        }

        return sesion.getAttribute("rol").toString();
    }

    public static boolean tieneRol(
            HttpServletRequest request, String... roles) {

        String actual = rol(request);

        for (String rol : roles) {
            if (rol.equals(actual)) {
                return true;
            }
        }

        return false;
    }

    public static boolean exigirSesion(
            HttpServletRequest request,
            HttpServletResponse response) throws IOException {

        if (!haySesion(request)) {
            response.sendRedirect(
                    request.getContextPath() + "/login.jsp");
            return false;
        }

        response.setHeader("Cache-Control", "no-store");
        return true;
    }

    public static boolean exigirRol(
            HttpServletRequest request,
            HttpServletResponse response,
            String... roles) throws IOException {

        if (!exigirSesion(request, response)) {
            return false;
        }

        if (!tieneRol(request, roles)) {
            response.sendRedirect(request.getContextPath()
                    + "/index.jsp?acceso=denegado");
            return false;
        }

        return true;
    }
}
