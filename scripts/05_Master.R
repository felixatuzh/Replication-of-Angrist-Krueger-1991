# Master Script 

invisible((function() {
  scripts <- c(
    "01_data_cleaning.R",
    "02_replication.R",
    "03_figures.R",
    "04_robustness_tex.R"
  )

  # Sourcing the files
  source_paths <- lapply(sys.frames(), function(frame) frame$ofile)
  source_paths <- unlist(rev(source_paths), use.names = FALSE)
  file_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  runner_paths <- c(source_paths, sub("^--file=", "", file_arg))

  if (interactive() && Sys.getenv("RSTUDIO") == "1" &&
      requireNamespace("rstudioapi", quietly = TRUE)) {
    editor_path <- tryCatch(
      rstudioapi::getSourceEditorContext()$path,
      error = function(err) character()
    )
    runner_paths <- c(runner_paths, editor_path)
  }

  runner_paths <- runner_paths[nzchar(runner_paths) & file.exists(runner_paths)]
  candidate_dirs <- unique(c(
    dirname(normalizePath(runner_paths, mustWork = TRUE)),
    getwd()
  ))

  script_dir <- NULL
  for (folder in candidate_dirs) {
    if (all(file.exists(file.path(folder, scripts)))) {
      script_dir <- folder
      break
    }
  }

  if (is.null(script_dir)) {
    missing <- lapply(candidate_dirs, function(folder) {
      scripts[!file.exists(file.path(folder, scripts))]
    })
    details <- paste(candidate_dirs, vapply(missing, paste, "", collapse = ", "),
                     sep = " is missing ")
    stop("Place run_all.R alongside the four analysis scripts.\n",
         paste(details, collapse = "\n"), call. = FALSE)
  }

  script_paths <- file.path(script_dir, scripts)
  raw_data <- file.path("data", "raw", "NEW7080.dta")
  project_dir <- script_dir
  while (!file.exists(file.path(project_dir, raw_data))) {
    parent <- dirname(project_dir)
    if (identical(parent, project_dir)) {
      stop("Could not find ", raw_data, " in ", script_dir,
           " or any parent folder.", call. = FALSE)
    }
    project_dir <- parent
  }

  # Relative path to project root
  previous_dir <- getwd()
  on.exit(setwd(previous_dir), add = TRUE)
  setwd(project_dir)

  dir.create(
    file.path(project_dir, "data", "processed"),
    recursive = TRUE,
    showWarnings = FALSE
  )

  for (script_path in script_paths) {
    message("Running ", basename(script_path))
    source(script_path, local = new.env(parent = globalenv()), chdir = FALSE,
           encoding = "UTF-8")
  }

  message("All four scripts completed.")
})())
