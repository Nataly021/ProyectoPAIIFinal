<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="com.mycompany.pawcarepaii.ConexionDB"%>
<%@page import="com.mycompany.pawcarepaii.Acceso"%>
<%@page import="com.mycompany.pawcarepaii.Util"%>
<%
    if (!Acceso.exigirSesion(request, response)) {
        return;
    }

    String paginaActiva = "veterinarios";
    String tituloPagina = "VETERINARIOS";
    String subtituloPagina = "Equipo médico de la clínica";

    boolean esAdmin = Acceso.tieneRol(request, Acceso.ADMIN);

    String[] campos = {"nombre", "especialidad", "colegiado",
        "telefono", "correo"};

    String accion = Util.limpiar(request.getParameter("accion"));
    boolean reenviado = accion.equals("guardar") || accion.equals("editar");

    String idEdicion = reenviado
            ? request.getParameter("id") : request.getParameter("editar");

    boolean editando = esAdmin && idEdicion != null
            && idEdicion.matches("\\d{1,9}");

    Map<String, String> d = new HashMap<>();
    List<String[]> veterinarios = new ArrayList<>();
    boolean cargaFallida = false;

    try (Connection cn = ConexionDB.getConexion()) {

        if (reenviado) {

            for (String c : campos) {
                d.put(c, Util.limpiar(request.getParameter(c)));
            }

        } else if (editando) {

            try (PreparedStatement ps = cn.prepareStatement(
                    "SELECT NombreCompleto, Especialidad, NumeroColegiado, "
                    + "Telefono, Correo FROM Veterinarios "
                    + "WHERE IdVeterinario = ? AND Estado = 1")) {

                ps.setInt(1, Integer.parseInt(idEdicion));

                try (ResultSet rs = ps.executeQuery()) {

                    if (rs.next()) {
                        d.put("nombre", rs.getString("NombreCompleto"));
                        d.put("especialidad", rs.getString("Especialidad"));
                        d.put("colegiado", rs.getString("NumeroColegiado"));
                        d.put("telefono", rs.getString("Telefono"));
                        d.put("correo", rs.getString("Correo"));
                    } else {
                        editando = false;
                    }
                }
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT IdVeterinario, NombreCompleto, Especialidad, "
                + "NumeroColegiado, Telefono, Correo FROM Veterinarios "
                + "WHERE Estado = 1 ORDER BY NombreCompleto");
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                veterinarios.add(new String[] {
                    String.valueOf(rs.getInt("IdVeterinario")),
                    rs.getString("NombreCompleto"),
                    rs.getString("Especialidad"),
                    rs.getString("NumeroColegiado"),
                    rs.getString("Telefono"),
                    rs.getString("Correo")
                });
            }
        }

    } catch (SQLException e) {
        cargaFallida = true;
        application.log("Error al cargar veterinarios", e);
    }
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Veterinarios</title>

    <link rel="stylesheet"
          href="${pageContext.request.contextPath}/css/estilos.css">

    <link rel="stylesheet"
          href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">
</head>

<body>

<div class="contenedor">

    <%@ include file="/WEB-INF/jspf/menu.jspf" %>

    <main class="principal">

        <%@ include file="/WEB-INF/jspf/banner.jspf" %>
        <%@ include file="/WEB-INF/jspf/mensajes.jspf" %>

        <% if (cargaFallida) { %>
            <div class="mensaje-error">
                <i class="fa-solid fa-triangle-exclamation"></i>
                No se pudieron cargar los veterinarios.
            </div>
        <% } %>

        <% if (esAdmin) { %>
        <section class="panel-formulario">

            <h2><%= editando ? "Editar veterinario" : "Registrar veterinario" %></h2>
            <p class="nota">Los campos con asterisco (*) son obligatorios.</p>

            <form action="${pageContext.request.contextPath}/VeterinarioServlet"
                  method="POST">

                <input type="hidden" name="accion"
                       value="<%= editando ? "editar" : "guardar" %>">

                <% if (editando) { %>
                    <input type="hidden" name="id"
                           value="<%= Util.esc(idEdicion) %>">
                <% } %>

                <div class="form-grid">

                    <div class="campo-form">
                        <label for="nombre">Nombre completo *</label>
                        <input type="text" id="nombre" name="nombre"
                               maxlength="100" required
                               value="<%= Util.esc(d.get("nombre")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="especialidad">Especialidad</label>
                        <input type="text" id="especialidad" name="especialidad"
                               maxlength="100"
                               value="<%= Util.esc(d.get("especialidad")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="colegiado">Número de colegiado</label>
                        <input type="text" id="colegiado" name="colegiado"
                               maxlength="30"
                               value="<%= Util.esc(d.get("colegiado")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="telefono">Teléfono</label>
                        <input type="text" id="telefono" name="telefono"
                               maxlength="20"
                               value="<%= Util.esc(d.get("telefono")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="correo">Correo electrónico</label>
                        <input type="email" id="correo" name="correo"
                               maxlength="150"
                               value="<%= Util.esc(d.get("correo")) %>">
                    </div>

                </div>

                <div class="form-botones">
                    <button type="submit" class="btn-guardar">
                        <i class="fa-solid fa-floppy-disk"></i>
                        <%= editando ? "Guardar cambios" : "Guardar veterinario" %>
                    </button>

                    <% if (editando) { %>
                        <a class="btn-secundario"
                           href="${pageContext.request.contextPath}/veterinarios.jsp">
                            Cancelar edición
                        </a>
                    <% } %>
                </div>

            </form>
        </section>
        <% } %>

        <section class="tabla-contenedor">

            <div class="tabla-encabezado">
                <div>
                    <h2>Veterinarios activos</h2>
                    <p>Profesionales que atienden en la clínica</p>
                </div>

                <div class="buscador">
                    <i class="fa-solid fa-magnifying-glass"></i>
                    <input type="text" id="buscarVeterinario"
                           placeholder="Buscar veterinario..."
                           onkeyup="filtrarTabla('buscarVeterinario', 'tablaVeterinarios')">
                </div>
            </div>

            <div class="tabla-responsive">
                <table class="tabla-datos" id="tablaVeterinarios">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Nombre</th>
                            <th>Especialidad</th>
                            <th>Colegiado</th>
                            <th>Teléfono</th>
                            <th>Correo</th>
                            <% if (esAdmin) { %><th>Acciones</th><% } %>
                        </tr>
                    </thead>
                    <tbody>
                    <% if (veterinarios.isEmpty()) { %>
                        <tr class="fila-vacia">
                            <td colspan="7" class="sin-registros">
                                <i class="fa-solid fa-user-doctor"></i>
                                No hay veterinarios registrados.
                            </td>
                        </tr>
                    <% } %>
                    <% for (String[] v : veterinarios) { %>
                        <tr>
                            <td><%= v[0] %></td>
                            <td><strong><%= Util.esc(v[1]) %></strong></td>
                            <td><%= Util.esc(Util.guion(v[2])) %></td>
                            <td><%= Util.esc(Util.guion(v[3])) %></td>
                            <td><%= Util.esc(Util.guion(v[4])) %></td>
                            <td><%= Util.esc(Util.guion(v[5])) %></td>
                            <% if (esAdmin) { %>
                            <td>
                                <div class="acciones">
                                    <a class="btn-accion editar" title="Editar"
                                       href="${pageContext.request.contextPath}/veterinarios.jsp?editar=<%= v[0] %>">
                                        <i class="fa-solid fa-pen"></i>
                                    </a>
                                    <form action="${pageContext.request.contextPath}/VeterinarioServlet"
                                          method="POST"
                                          onsubmit="return confirmar('¿Eliminar este veterinario?')">
                                        <input type="hidden" name="accion" value="eliminar">
                                        <input type="hidden" name="id" value="<%= v[0] %>">
                                        <button type="submit" class="btn-accion eliminar"
                                                title="Eliminar">
                                            <i class="fa-solid fa-trash"></i>
                                        </button>
                                    </form>
                                </div>
                            </td>
                            <% } %>
                        </tr>
                    <% } %>
                    </tbody>
                </table>
            </div>

        </section>

    </main>

</div>

<script src="${pageContext.request.contextPath}/js/app.js"></script>

</body>
</html>
