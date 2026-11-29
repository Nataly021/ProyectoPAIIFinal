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

    String paginaActiva = "propietarios";
    String tituloPagina = "PROPIETARIOS";
    String subtituloPagina = "Datos de contacto de los dueños";

    boolean puedeEditar =
            Acceso.tieneRol(request, Acceso.ADMIN, Acceso.RECEPCION);

    String[] campos = {"nombre", "dni", "telefono", "correo", "direccion"};

    String accion = Util.limpiar(request.getParameter("accion"));
    boolean reenviado = accion.equals("guardar") || accion.equals("editar");

    String idEdicion = reenviado
            ? request.getParameter("id") : request.getParameter("editar");

    boolean editando = puedeEditar && idEdicion != null
            && idEdicion.matches("\\d{1,9}");

    Map<String, String> d = new HashMap<>();
    List<String[]> propietarios = new ArrayList<>();
    boolean cargaFallida = false;

    String sqlLista =
            "SELECT p.IdPropietario, p.NombreCompleto, p.DNI, p.Telefono, "
            + "p.Correo, "
            + "(SELECT COUNT(*) FROM Mascotas m "
            + "WHERE m.IdPropietario = p.IdPropietario AND m.Estado = 1) "
            + "AS TotalMascotas "
            + "FROM Propietarios p WHERE p.Estado = 1 "
            + "ORDER BY p.NombreCompleto";

    try (Connection cn = ConexionDB.getConexion()) {

        if (reenviado) {

            for (String c : campos) {
                d.put(c, Util.limpiar(request.getParameter(c)));
            }

        } else if (editando) {

            try (PreparedStatement ps = cn.prepareStatement(
                    "SELECT NombreCompleto, DNI, Telefono, Correo, Direccion "
                    + "FROM Propietarios "
                    + "WHERE IdPropietario = ? AND Estado = 1")) {

                ps.setInt(1, Integer.parseInt(idEdicion));

                try (ResultSet rs = ps.executeQuery()) {

                    if (rs.next()) {
                        d.put("nombre", rs.getString("NombreCompleto"));
                        d.put("dni", rs.getString("DNI"));
                        d.put("telefono", rs.getString("Telefono"));
                        d.put("correo", rs.getString("Correo"));
                        d.put("direccion", rs.getString("Direccion"));
                    } else {
                        editando = false;
                    }
                }
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(sqlLista);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                propietarios.add(new String[] {
                    String.valueOf(rs.getInt("IdPropietario")),
                    rs.getString("NombreCompleto"),
                    rs.getString("DNI"),
                    rs.getString("Telefono"),
                    rs.getString("Correo"),
                    String.valueOf(rs.getInt("TotalMascotas"))
                });
            }
        }

    } catch (SQLException e) {
        cargaFallida = true;
        application.log("Error al cargar propietarios", e);
    }
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>PawCare | Propietarios</title>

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
                No se pudieron cargar los propietarios.
            </div>
        <% } %>

        <% if (puedeEditar) { %>
        <section class="panel-formulario">

            <h2><%= editando ? "Editar propietario" : "Registrar propietario" %></h2>
            <p class="nota">Los campos con asterisco (*) son obligatorios.</p>

            <form action="${pageContext.request.contextPath}/PropietarioServlet"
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
                        <label for="dni">DNI</label>
                        <input type="text" id="dni" name="dni"
                               maxlength="20"
                               value="<%= Util.esc(d.get("dni")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="telefono">Teléfono *</label>
                        <input type="text" id="telefono" name="telefono"
                               maxlength="20" required
                               value="<%= Util.esc(d.get("telefono")) %>">
                    </div>

                    <div class="campo-form">
                        <label for="correo">Correo electrónico</label>
                        <input type="email" id="correo" name="correo"
                               maxlength="150"
                               value="<%= Util.esc(d.get("correo")) %>">
                    </div>

                    <div class="campo-form ancho-completo">
                        <label for="direccion">Dirección</label>
                        <input type="text" id="direccion" name="direccion"
                               maxlength="250"
                               value="<%= Util.esc(d.get("direccion")) %>">
                    </div>

                </div>

                <div class="form-botones">
                    <button type="submit" class="btn-guardar">
                        <i class="fa-solid fa-floppy-disk"></i>
                        <%= editando ? "Guardar cambios" : "Guardar propietario" %>
                    </button>

                    <% if (editando) { %>
                        <a class="btn-secundario"
                           href="${pageContext.request.contextPath}/propietarios.jsp">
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
                    <h2>Propietarios registrados</h2>
                    <p>Personas responsables de las mascotas</p>
                </div>

                <div class="buscador">
                    <i class="fa-solid fa-magnifying-glass"></i>
                    <input type="text" id="buscarPropietario"
                           placeholder="Buscar propietario..."
                           onkeyup="filtrarTabla('buscarPropietario', 'tablaPropietarios')">
                </div>
            </div>

            <div class="tabla-responsive">
                <table class="tabla-datos" id="tablaPropietarios">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Nombre</th>
                            <th>DNI</th>
                            <th>Teléfono</th>
                            <th>Correo</th>
                            <th>Mascotas</th>
                            <% if (puedeEditar) { %><th>Acciones</th><% } %>
                        </tr>
                    </thead>
                    <tbody>
                    <% if (propietarios.isEmpty()) { %>
                        <tr class="fila-vacia">
                            <td colspan="7" class="sin-registros">
                                <i class="fa-solid fa-address-book"></i>
                                No hay propietarios registrados.
                            </td>
                        </tr>
                    <% } %>
                    <% for (String[] p : propietarios) { %>
                        <tr>
                            <td><%= p[0] %></td>
                            <td><strong><%= Util.esc(p[1]) %></strong></td>
                            <td><%= Util.esc(Util.guion(p[2])) %></td>
                            <td><%= Util.esc(p[3]) %></td>
                            <td><%= Util.esc(Util.guion(p[4])) %></td>
                            <td><%= p[5] %></td>
                            <% if (puedeEditar) { %>
                            <td>
                                <div class="acciones">
                                    <a class="btn-accion editar" title="Editar"
                                       href="${pageContext.request.contextPath}/propietarios.jsp?editar=<%= p[0] %>">
                                        <i class="fa-solid fa-pen"></i>
                                    </a>
                                    <form action="${pageContext.request.contextPath}/PropietarioServlet"
                                          method="POST"
                                          onsubmit="return confirmar('¿Eliminar este propietario?')">
                                        <input type="hidden" name="accion" value="eliminar">
                                        <input type="hidden" name="id" value="<%= p[0] %>">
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
