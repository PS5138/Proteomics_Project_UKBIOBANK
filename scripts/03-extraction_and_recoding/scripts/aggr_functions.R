get_mean <- function(recoded, colname_prefix) {
    return(apply(recoded %>% select(starts_with(colname_prefix)), 1, 
        function(x) if_else(
        sum(!is.na(x)) == 0, 
        NA, 
        min(x, rm.na = TRUE)
        )
    ))
}

drop_col <- function(keep_col_mask, colname_prefix) {
    return(keep_col_mask & !startsWith(names(keep_col_mask), colname_prefix))
}