#
# This is a Shiny web application. You can run the application by clicking
# the 'Run App' button above.
#
# Find out more about building applications with Shiny here:
#
#    https://shiny.posit.co/
#

library(shiny)
library(dplyr)
library(ggplot2)
library(lubridate)
library(plotly)


raw <- read.csv("2025 Isotope CSU Huddleston Data.csv")

print(names(raw))

data <- raw %>%
  select(
    location = Location,
    Date,
    d18O = d18O,
    d_excess = d.excess,
    Latitude,
    Longitude,
    Elevation = Elevation..m.,
    precipitation = precip..mL.,
    month
  )

ui <- fluidPage(

  titlePanel("Water Isotope Analysis"),

  sidebarLayout(
    sidebarPanel(

      selectInput("var", "Choose variable to analyze:",
                  choices = c("δ18O" = "d18O",
                              "D-excess" = "d_excess",
                              "Precipitation" = "precipitation"),
                  selected = "d18O"),

      selectInput("avg", "Average data by:",
                  choices = c("None" = "none",
                              "Month (across years)" = "month"),
                  selected = "none"),

      selectInput("site", "Select Location:",
                  choices = c("All", unique(data$location)),
                  selected = "All")
    ),

    #I changed plotOutput to plotlyOutput
    mainPanel(
      plotlyOutput("avgPlot")
    )
  )
)

server <- function(input, output) {

  averaged_data <- reactive({

    # Filter for selected location
    df <- data
    if (input$site != "All") {
      df <- df %>% filter(location == input$site)
    }

    # No averaging
    if (input$avg == "none") {
      return(df)
    }

    # Monthly averaging
    if (input$avg == "month") {
      df %>%
        group_by(month) %>%
        summarize(
          value = mean(.data[[input$var]], na.rm = TRUE),
          elevation_mean = mean(Elevation, na.rm = TRUE)
        )
    }
  })

  output$avgPlot <- renderPlotly({

    df <- averaged_data()

    # No averaging → histogram
    if (input$avg == "none") {
        ggplot(df, aes_string(input$var)) +
        geom_histogram(fill = "steelblue", color = "white") +
        theme_minimal()
    }

    # Monthly averaging
    else if (input$avg == "month") {

      df$elev_scaled <- df$elevation_mean / max(df$elevation_mean, na.rm = TRUE) *
        max(df$value, na.rm = TRUE)

      p <- ggplot(df, aes(x = month)) +
        geom_line(aes(y = value, color = "Isotope Value")) +
        geom_point(aes(y = value, color = "Isotope Value"), size = 3) +
        geom_line(aes(y = elev_scaled, color = "Elevation")) +
        geom_point(aes(y = elev_scaled, color = "Elevation"), size = 3) +
        scale_color_manual(
          name = "Legend",
          values = c("Isotope Value" = "darkgreen", "Elevation" = "blue")
        ) +
        scale_x_continuous(breaks = 1:12) +
        scale_y_continuous(
          name = paste("Mean", input$var),
    #I think Plotly removed the elevation axis on my graph
          sec.axis = sec_axis(
            ~ . * max(df$elevation_mean, na.rm = TRUE) / max(df$value, na.rm = TRUE),
            name = "Mean Elevation (m)"
          )
        ) +
        labs(title = paste("Monthly Average of", input$var, "with Elevation")) +
        theme_minimal() +
        theme(
          legend.position = c(0.5, 0.1),
          legend.background = element_rect(fill = "white", color = "black")
        )

      return(ggplotly(p))
    }
  })
}

  shinyApp(ui, server)
