#' Find the closest index to a given time in years BP
#'
#' Internal function
#'
#' @details For each date, the closest time step is found with a binary search
#'   ([findInterval()]) among the sorted time steps, rather than by computing
#'   the distance to every time step. When a date is equally close to two time
#'   steps, the one that comes first in `time_steps` is chosen, as
#'   `which.min(abs(time_bp - time_steps))` would.
#'
#' @param time_bp vector of times BP (without `NA`)
#' @param time_steps time steps for which reconstructions are available
#' @returns the indeces for the relevant time steps
#' @keywords internal

time_bp_to_index <- function(time_bp, time_steps) {
  # a missing date has no closest time step
  if (anyNA(time_bp)) {
    stop("dates (time_bp or time_ce) should not contain NA values")
  }
  # give warning if some dates are too extreme
  time_steps_ordered <- sort(time_steps)
  # if you have only one time step within your database you cannot calculate the
  # range between min and max time steps the following if statement was added
  # because otherwise you would get NAs
  if (length(time_steps_ordered) != 1) {
    # calculate the range between the min and the max time steps this allow to
    # check if the dates within your data frame are within a sensible range of
    # the database's time steps
    # nolint start (the brackets are too many)
    range_minmax <- c(
      head(time_steps_ordered, n = 1)[1] -
        (abs(head(time_steps_ordered, n = 2)[1] -
          head(time_steps_ordered, n = 2)[2]) / 2),
      tail(time_steps_ordered, n = 1)[1] +
        (abs(tail(time_steps_ordered, n = 2)[1] -
          tail(time_steps_ordered, n = 2)[2]) / 2)
    )
    # nolint end
    if (any(time_bp < range_minmax[1]) || any(time_bp > range_minmax[2])) {
      warning(
        "Some dates are out of the range of the available time series.\n",
        "They will be assigned to the most extreme time point available, ",
        "but this\n",
        "might not make sense. The potentially problematic dates are:\n",
        time_bp[
          which((time_bp < range_minmax[1]) | (time_bp > range_minmax[2]))
        ]
      )
    }
  }
  # get indeces: for each date, the index of the closest time step, i.e.
  # which.min(abs(time_bp - time_steps)), which picks the first time step (in
  # the order of time_steps) when two are equally close. Rather than computing
  # the distance to every time step for every date, we find with a binary
  # search the time steps just below and just above each date, and pick the
  # closest of the two.
  # sort the time steps (order() is stable, so we keep the first index of any
  # duplicated time step, as which.min() would)
  steps_order <- order(time_steps)
  steps_order <- steps_order[!duplicated(time_steps[steps_order])]
  steps_sorted <- time_steps[steps_order]
  # position of the last time step at or below each date (0 if none)
  pos_below <- findInterval(time_bp, steps_sorted)
  # the time steps just below and just above each date (the first or the
  # last time step for dates outside the range of the time steps)
  pos_below_valid <- pmax(pos_below, 1L)
  pos_above_valid <- pmin(pos_below + 1L, length(steps_sorted))
  dist_below <- abs(time_bp - steps_sorted[pos_below_valid])
  dist_above <- abs(time_bp - steps_sorted[pos_above_valid])
  index_below <- steps_order[pos_below_valid]
  index_above <- steps_order[pos_above_valid]
  # pick the closest; for ties, the time step that comes first in time_steps
  use_above <- (dist_above < dist_below) |
    (dist_above == dist_below & index_above < index_below)
  time_indeces <- ifelse(use_above, index_above, index_below)
  return(time_indeces)
}
