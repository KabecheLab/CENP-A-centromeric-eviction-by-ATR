Dialog.create("Welcome to Craq Plus");
Dialog.addChoice("Analysis Type", newArray("Colocalization"), "Colocalization");
Dialog.show();
analysisType = Dialog.getChoice();

if (analysisType == "Colocalization") {
    Dialog.create("Colocalization Settings");
    Dialog.addMessage("Colocalizes CENP-A to UBTF");
    Dialog.addNumber("DAPI Channel:", 4);
    Dialog.addNumber("CENP-A Channel:", 2);
    Dialog.addNumber("UBTF Channel:", 1);
    Dialog.addNumber("GFP Channel:", 3);
    Dialog.addCheckbox("Enable Batch Mode", true);
    Dialog.show();
    DAPIChannel = Dialog.getNumber();
    CENPAChannel = Dialog.getNumber();
    UBTFChannel = Dialog.getNumber();
    GFPChannel = Dialog.getNumber();
    batchMode = Dialog.getCheckbox();
}

if (batchMode) {
    setBatchMode(true);
}

mainDir = getDirectory("Choose the main directory containing subdirectories");
folderList = getFileList(mainDir);
for (folderIndex = 0; folderIndex < folderList.length; folderIndex++) {
    folderPath = mainDir + folderList[folderIndex] + "/";
    if (File.isDirectory(folderPath)) {
        fileList = getFileList(folderPath);
        for (fileIndex = 0; fileIndex < fileList.length; fileIndex++) {
            path = folderPath + fileList[fileIndex];
            if (endsWith(fileList[fileIndex], ".csv")) {
                continue;
            }
            run("Bio-Formats Importer", "open=[" + path + "] autoscale color_mode=Default rois_import=[ROI manager] view=Hyperstack stack_order=XYCZT");
            filename = getTitle();
            imageName = fileList[fileIndex].substring(0, fileList[fileIndex].lastIndexOf("."));

            if (analysisType == "Colocalization") {
                selectWindow(filename);
                Stack.setChannel(GFPChannel);
                run("Duplicate...", "title=Mask duplicate channels=" + DAPIChannel);
                setAutoThreshold("Huang 2 dark");
                run("Convert to Mask");
                run("Shape Smoothing", "relative_proportion_fds=2 absolute_number_fds=2 keep=[Relative_proportion of FDs] black");
                run("Analyze Particles...", "size=100-800 circularity=0.65-1.00 exclude add");
                close("Mask");

		run("Set Measurements...", "area mean min integrated display redirect=None decimal=4");

                DAPIcount = roiManager("count");
                for (i = DAPIcount - 1; i >= 0; i--) {
                    roiManager("select", i);
                    selectWindow(filename);
                    run("Duplicate...", "title=GFP duplicate channels=" + GFPChannel);
                    run("Measure");
                    MeanGFP = getResult("Mean", nResults-1);
                    close("GFP");
                    
                    if (MeanGFP < 12000) {
                        roiManager("Delete");
                    }
                }
                
                if (isOpen("Results")) {
                    selectWindow("Results");
                    close("Results");
                }
                
                

                DAPIcount = roiManager("count");
                
                if (DAPIcount == 0) {
                    close(filename);
                    continue;
                }
                
                for (i = 0; i < DAPIcount; i++) {
                    roiManager("select", i);
                    selectWindow(filename);
                    run("Duplicate...", "title=CENPA duplicate channels=" + CENPAChannel);
                    selectWindow(filename);
                    run("Duplicate...", "title=UBTF duplicate channels=" + UBTFChannel);
                    
                    run("Colocalization Threshold", "channel_1=CENPA channel_2=UBTF use=[Channel 1] channel=[Red : Green] set pearson's pearson's_0 pearson's_1 mander's mander's_0");
                    
                    close("CENPA");
                    close("UBTF");
                }
                
                if (isOpen("Results")) {
                    selectWindow("Results");
                    saveAs("Results", folderPath + imageName + "_r.csv");
                    close("Results");
                }
                roiManager("deselect");
                roiManager("delete");
                close("ROI Manager");
            }
            close(filename);
        }
    }
}

if (batchMode) {
    setBatchMode(false);
}
