-- Alt+1..9 jump to that buffer; Alt+0 jumps to the last one
for tab = 0, 9 do
    vim.keymap.set("n", "<M-" .. tab .. ">", function()
        require("bufferline").go_to(tab)
    end, { silent = true })
end

require("bufferline").setup {
    highlights = {
        buffer_selected = {
            italic = false,
        },
    },
    options = {
        show_close_icon = false,
        offsets = {
            {
                filetype = "NvimTree",
                text = " Explorer",
                highlight = "NvimTreeNormal",
                text_align = "left",
            },
        },
    },
}
